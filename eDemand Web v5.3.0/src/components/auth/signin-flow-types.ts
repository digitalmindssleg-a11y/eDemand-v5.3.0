import type { AuthenticationMode } from "@/components/auth/use-customer-auth";

export type SigninIdentity =
  | { type: "phone"; value: string; countryCode: string }
  | { type: "email"; value: string };

export type SigninStep =
  | { name: "entry"; mode: "phone" | "email" }
  | {
      name: "otp";
      identity: SigninIdentity;
      authenticationMode: AuthenticationMode;
      purpose: "login" | "register";
    }
  | { name: "password"; identity: SigninIdentity }
  | {
      name: "set-password";
      identity: SigninIdentity;
      authenticationMode: AuthenticationMode;
      resetToken?: string;
    }
  // authenticationMode is absent on the Google route — there is no OTP step to
  // fall back to there, the user has to redo the popup instead.
  | {
      name: "profile";
      identity: SigninIdentity;
      authenticationMode?: AuthenticationMode;
      uid?: string;
      initialUsername?: string;
    }
  | { name: "forgot-otp"; identity: SigninIdentity; authenticationMode: AuthenticationMode }
  | {
      name: "reset-password";
      identity: SigninIdentity;
      authenticationMode: AuthenticationMode;
      resetToken?: string;
    };
