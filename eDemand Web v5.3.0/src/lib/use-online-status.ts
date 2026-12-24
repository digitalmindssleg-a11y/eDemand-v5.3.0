import { useEffect, useState } from "react";

/**
 * True once the client has mounted and detected it's offline (browser
 * `online`/`offline` events). Starts `false` on both server and first
 * client render — `navigator.onLine` is unavailable during SSR and reading
 * it immediately would cause a hydration mismatch — then updates a tick
 * later once mounted, same pattern as `useHasHydrated`.
 *
 * `navigator.onLine` / the `offline` event only reflect whether the OS
 * thinks a network interface is up — a flaky adapter, VPN, or captive
 * portal can report false while requests still succeed. So a reported
 * "offline" is just a hint — confirmed here with a real, cheap,
 * cache-busted ping before trusting it.
 */
export function useOnlineStatus(): boolean {
  const [isOffline, setIsOffline] = useState(false);

  useEffect(() => {
    let cancelled = false;

    const confirmOffline = async (): Promise<boolean> => {
      try {
        await fetch("/favicon.ico", { method: "HEAD", cache: "no-store" });
        return false;
      } catch {
        return true;
      }
    };

    const checkOffline = () => {
      confirmOffline().then((reallyOffline) => {
        if (!cancelled) setIsOffline(reallyOffline);
      });
    };

    if (!navigator.onLine) checkOffline();

    const handleOnline = () => setIsOffline(false);
    const handleOffline = () => checkOffline();

    window.addEventListener("online", handleOnline);
    window.addEventListener("offline", handleOffline);
    return () => {
      cancelled = true;
      window.removeEventListener("online", handleOnline);
      window.removeEventListener("offline", handleOffline);
    };
  }, []);

  return isOffline;
}
