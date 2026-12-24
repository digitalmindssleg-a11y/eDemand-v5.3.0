"use client";

import { useEffect, useRef, type ComponentProps, type MouseEvent } from "react";
import { useRouter } from "next/router";
import { Link } from "@/components/ui/locale-link";
import { useRequireAuth } from "@/lib/use-require-auth";
import { useAppSelector } from "@/store/hooks";
import { useTranslation } from "@/lib/i18n/translation-context";
import { localizePath } from "@/lib/i18n/locale-path";
import { siteConfig } from "@/lib/site-config";

/**
 * Every chat deep-link lands on /chats/..., which is withAuth-guarded — a
 * logged-out tap would navigate there only to be bounced to home with the
 * sign-in modal, losing both the page the user was on and the chat they
 * wanted. Gate the click instead: stay put, show the login gate (bottom
 * sheet on mobile, sign-in dialog on desktop — see useRequireAuth), and once
 * the user is signed in continue to the chat they originally clicked.
 *
 * Drop-in replacement for <Link> from locale-link; href stays unprefixed.
 */
export function ChatLink({ onClick, ...props }: ComponentProps<typeof Link>) {
  const { isLoggedIn, requireAuth } = useRequireAuth();
  const { lang, defaultLocale } = useTranslation();
  const router = useRouter();
  // AuthModal lives in the layout and never unmounts, so "the user gave up"
  // is only observable as both its flags going false while still logged out.
  const authUiOpen = useAppSelector(
    (state) => state.authModal.open || state.authModal.gateOpen
  );
  // Not state: nothing renders from it, and setState here would fire on the
  // isLoggedIn flip (cascading render) for no visual gain.
  const pendingHrefRef = useRef<string | null>(null);

  useEffect(() => {
    const target = pendingHrefRef.current;
    if (!target) return;
    if (!isLoggedIn) {
      // Gate dismissed without signing in — drop the intent so a later login
      // from somewhere else (header, another gate) doesn't yank the user
      // into a chat they've since moved on from.
      if (!authUiOpen) pendingHrefRef.current = null;
      return;
    }
    pendingHrefRef.current = null;
    const href = localizePath(target, lang, defaultLocale);
    // Same constraint locale-link works around: a static export only ships
    // the shared dynamic page, so a prefixed href has no route to soft-nav
    // to. Full browser navigation instead.
    if (!siteConfig.seoEnabled && lang !== defaultLocale) {
      window.location.href = href;
      return;
    }
    router.push(href);
  }, [isLoggedIn, authUiOpen, lang, defaultLocale, router]);

  function handleClick(event: MouseEvent<HTMLAnchorElement>) {
    onClick?.(event);
    if (isLoggedIn || event.defaultPrevented) return;
    if (typeof props.href === "string") pendingHrefRef.current = props.href;
    // Must prevent before locale-link's own handler sees the event — it bails
    // on an already-prevented event, otherwise a non-default locale would
    // hard-navigate to the guarded page anyway.
    event.preventDefault();
    requireAuth(() => {});
  }

  return <Link {...props} onClick={handleClick} />;
}
