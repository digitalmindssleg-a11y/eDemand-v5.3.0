"use client";

import { useEffect, useState } from "react";

/** Ticks a mm:ss countdown down to zero; call `restart()` after a resend, or
 * `restart(seconds)` to hold the button for longer than usual (the API answers
 * 429 once an identity burns its OTP allowance — see RATE_LIMIT_COOLDOWN_SECONDS). */
export function useResendCountdown(initialSeconds = 60) {
  const [secondsLeft, setSecondsLeft] = useState(initialSeconds);

  useEffect(() => {
    if (secondsLeft <= 0) return;
    const timer = setInterval(() => {
      setSecondsLeft((current) => Math.max(0, current - 1));
    }, 1000);
    return () => clearInterval(timer);
  }, [secondsLeft]);

  const restart = (seconds: number = initialSeconds) => setSecondsLeft(seconds);
  const label = `${String(Math.floor(secondsLeft / 60)).padStart(2, "0")}:${String(secondsLeft % 60).padStart(2, "0")}`;

  return { secondsLeft, label, canResend: secondsLeft === 0, restart };
}
