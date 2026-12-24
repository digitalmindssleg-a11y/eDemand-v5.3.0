"use client";

import { isAxiosError } from "axios";
import type { ConfirmationResult, RecaptchaVerifier } from "firebase/auth";
import {
  verifyUserApi,
  manageUserApi,
  verifyOTPApi,
  resendOTPApi,
  changePasswordApi,
  getSettingsApi,
} from "@/api/apiRoutes";
import {
  getFirebaseAuth,
  googleProvider,
  fetchFcmToken,
  fetchFirebaseIdToken,
} from "@/lib/firebase";
import { useAppDispatch } from "@/store/hooks";
import { setToken, setUserData, clearAuth, type AuthUser } from "@/store/slices/auth-slice";
import { setSettings } from "@/store/slices/settings-slice";

declare global {
  interface Window {
    confirmationResult?: ConfirmationResult;
  }
}

export type IdentifierMode = "phone" | "email";
export type AuthenticationMode = "firebase" | "sms_gateway";

export interface VerifyUserResponse {
  error: boolean;
  message: string;
  message_code: number | string;
  has_password?: boolean;
  authentication_mode?: AuthenticationMode;
}

export interface ManageUserResponse {
  error: boolean;
  message: string;
  data?: AuthUser;
  token?: string;
}

export interface VerifyOtpResponse {
  error: boolean;
  message: string;
  reset_token?: string;
  user?: AuthUser;
}

export interface ChangePasswordResponse {
  error: boolean;
  message: string;
}

/** Backend returns message_code as a string ("102") despite the doc showing it as a number — normalize. */
export function toMessageCode(value: VerifyUserResponse["message_code"]): number {
  return Number(value);
}

function identityBody(mode: IdentifierMode, value: string, countryCode: string) {
  return mode === "email" ? { email: value } : { mobile: value, country_code: countryCode };
}

/** How long to lock the resend button after the API answers 429. The server
 * window is 5 requests / 10 minutes per identity + route (ED-26), so waiting
 * the full window out is the only thing that reliably clears it. */
export const RATE_LIMIT_COOLDOWN_SECONDS = 600;

/** Literal message the API returns (HTTP 200, error: true) when the identity
 * carries no proof — a missing/mismatched id_token in firebase mode, or no
 * recent verify_otp in sms_gateway mode (ED-07/ED-08). */
const OTP_PROOF_MESSAGE = "otp not verified";

function responseMessage(error: unknown): string | undefined {
  if (isAxiosError(error)) {
    const data = error.response?.data as { message?: string | string[] } | undefined;
    if (Array.isArray(data?.message)) return data.message.join(" ");
    if (typeof data?.message === "string") return data.message;
    return undefined;
  }
  return error instanceof Error ? error.message : undefined;
}

/** True when the API rejected the call for lack of identity proof. The caller
 * has to send the user back to the OTP step — a fresh id_token (firebase) or a
 * fresh verify_otp (sms_gateway) is the only way forward. */
export function isOtpProofError(error: unknown): boolean {
  return responseMessage(error)?.trim().toLowerCase() === OTP_PROOF_MESSAGE;
}

/** True for the OTP throttle answer (HTTP 429, ED-26). Never auto-retry on
 * this — each retry extends the window. */
export function isRateLimitError(error: unknown): boolean {
  return isAxiosError(error) && error.response?.status === 429;
}

const FIREBASE_ERROR_KEYS: Record<string, string> = {
  "auth/invalid-verification-code": "auth.errors.firebase.invalidCode",
  "auth/code-expired": "auth.errors.firebase.codeExpired",
  "auth/too-many-requests": "auth.errors.firebase.tooManyRequests",
  "auth/popup-closed-by-user": "auth.errors.firebase.popupClosed",
};

/** Extracts a user-facing message from an API/Firebase error, falling back to a generic string. */
export function getAuthErrorMessage(
  error: unknown,
  fallback: string,
  t?: (key: string) => string
): string {
  // Both arrive as bare English strings from the API — prefer our own
  // translated copy, which also explains what the user should do next.
  if (t && isRateLimitError(error)) return t("auth.errors.rateLimited");
  if (t && isOtpProofError(error)) return t("auth.errors.otpNotVerified");
  if (isAxiosError(error)) {
    const data = error.response?.data as { message?: string | string[] } | undefined;
    if (Array.isArray(data?.message)) return data.message.join(" ");
    if (typeof data?.message === "string") return data.message;
  }
  if (error && typeof error === "object" && "code" in error) {
    const code = String((error as { code: unknown }).code);
    if (FIREBASE_ERROR_KEYS[code] && t) return t(FIREBASE_ERROR_KEYS[code]);
  }
  if (error instanceof Error && error.message) return error.message;
  return fallback;
}

/** Resolves the FCM token, but never blocks login longer than 5s on a stalled permission prompt. */
export async function ensureFcmToken(): Promise<string | undefined> {
  const timeout = new Promise<undefined>((resolve) => setTimeout(() => resolve(undefined), 5000));
  const token = await Promise.race([fetchFcmToken(), timeout]);
  return token ?? undefined;
}

export function useCustomerAuth() {
  const dispatch = useAppDispatch();

  const verifyIdentity = async (params: {
    mode: IdentifierMode;
    value: string;
    countryCode: string;
    passwordUpdate: "0" | "1";
    loginType: string;
    uid?: string;
  }): Promise<VerifyUserResponse> => {
    return verifyUserApi({
      ...identityBody(params.mode, params.value, params.countryCode),
      password_update: params.passwordUpdate,
      login_type: params.loginType,
      uid: params.uid,
    });
  };

  const sendOtp = async (params: {
    mode: IdentifierMode;
    value: string;
    countryCode: string;
    authenticationMode: AuthenticationMode;
    loginType: string;
    recaptchaVerifier?: RecaptchaVerifier;
  }): Promise<void> => {
    if (params.mode === "phone" && params.authenticationMode === "firebase") {
      if (!params.recaptchaVerifier) throw new Error("Verification is not ready yet, please retry.");
      const { signInWithPhoneNumber } = await import("firebase/auth");
      const confirmationResult = await signInWithPhoneNumber(
        getFirebaseAuth(),
        `${params.countryCode}${params.value}`,
        params.recaptchaVerifier
      );
      window.confirmationResult = confirmationResult;
      return;
    }
    const response = await resendOTPApi({
      ...identityBody(params.mode, params.value, params.countryCode),
      login_type: params.loginType,
    });
    if (response?.error) throw new Error(response.message ?? "Failed to send verification code.");
  };

  const verifyOtp = async (params: {
    mode: IdentifierMode;
    value: string;
    countryCode: string;
    otp: string;
    authenticationMode: AuthenticationMode;
    passwordUpdate: "0" | "1";
    loginType: string;
  }): Promise<VerifyOtpResponse> => {
    if (params.mode === "phone" && params.authenticationMode === "firebase") {
      if (!window.confirmationResult) {
        throw new Error("Your verification session expired, please request a new code.");
      }
      await window.confirmationResult.confirm(params.otp);
      return { error: false, message: "" };
    }
    return verifyOTPApi({
      ...identityBody(params.mode, params.value, params.countryCode),
      otp: params.otp,
      password_update: params.passwordUpdate,
      login_type: params.loginType,
    });
  };

  const loginOrRegister = async (
    params: Record<string, string | number | boolean | undefined>,
    options?: { attachIdToken?: boolean }
  ): Promise<ManageUserResponse> => {
    const fcmId = await ensureFcmToken();
    // Since 5.3.0 manage_user won't take a bare phone/e-mail/uid as proof of
    // identity: a passwordless login has to carry the Firebase ID token of the
    // user that just passed the phone OTP / Google popup (ED-07).
    //
    // The default heuristic skips the token when a password is posted — a
    // password login is proof on its own, and a leftover Firebase session from
    // an earlier login would otherwise send a token for a different account
    // than the one being signed into. Registration breaks that rule: the new
    // account's password is posted *together* with the firebase-verified
    // identity, and the server still wants the token — callers that know the
    // identity was just proven by Firebase pass attachIdToken explicitly.
    const attachIdToken = options?.attachIdToken ?? !params.password;
    const idToken = params.id_token || !attachIdToken ? undefined : await fetchFirebaseIdToken();
    const response: ManageUserResponse = await manageUserApi({
      ...params,
      id_token: idToken ?? undefined,
      web_fcm_id: fcmId,
    });
    if (!response?.error && response?.token) {
      dispatch(setToken(response.token));
      if (response.data) dispatch(setUserData(response.data));
      // get_settings only includes payment_gateways_settings for an
      // authenticated request — AppBootstrap's own fetch ran as a guest
      // (before this token existed) and nothing re-triggers it, so refresh
      // here to pick up the authenticated gateway config right away instead
      // of leaving checkout's "Pay on Service only" fallback until its own
      // lazy refetch happens to run.
      getSettingsApi().then((settingsResponse) => {
        if (settingsResponse?.data) dispatch(setSettings(settingsResponse.data));
      });
    }
    return response;
  };

  const setPassword = async (
    params: Record<string, string | undefined>
  ): Promise<ChangePasswordResponse> => {
    // change_password has three paths; only the firebase reset needs the new
    // id_token proof (ED-08). The logged-in path identifies itself with
    // old_password + Bearer token, and the sms_gateway reset with reset_token —
    // neither should carry one.
    const needsIdToken = !params.reset_token && !params.old_password && !params.id_token;
    const idToken = needsIdToken ? await fetchFirebaseIdToken() : null;
    return changePasswordApi({ ...params, id_token: idToken ?? undefined });
  };

  /** Drops the local session after a password reset — the server deletes every
   * token of the account on reset (ED-23), so anything held here is already
   * dead and would only surface as a 401 on the next call. */
  const clearSession = () => {
    dispatch(clearAuth());
  };

  const googleSignIn = async (): Promise<{
    uid: string;
    email?: string;
    displayName?: string;
  }> => {
    const { signInWithPopup } = await import("firebase/auth");
    const result = await signInWithPopup(getFirebaseAuth(), googleProvider);
    return {
      uid: result.user.uid,
      email: result.user.email ?? undefined,
      displayName: result.user.displayName ?? undefined,
    };
  };

  return {
    verifyIdentity,
    sendOtp,
    verifyOtp,
    loginOrRegister,
    setPassword,
    googleSignIn,
    clearSession,
  };
}
