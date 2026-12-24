import type { AuthenticationMode } from "@/components/auth/use-customer-auth";

export type SignupIdentity =
  | { type: "phone"; value: string; countryCode: string }
  | { type: "email"; value: string };

export type SignupStep =
  | { name: "options" }
  | { name: "phone" }
  | { name: "phone-otp"; phone: string; countryCode: string; authenticationMode: AuthenticationMode }
  | { name: "email" }
  | { name: "email-otp"; email: string; authenticationMode: AuthenticationMode }
  // authenticationMode is absent on the Google route — there is no OTP step to
  // fall back to there, the user has to redo the popup instead.
  | {
      name: "profile";
      identity: SignupIdentity;
      authenticationMode?: AuthenticationMode;
      uid?: string;
      initialUsername?: string;
    };
