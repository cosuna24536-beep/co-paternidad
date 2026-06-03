import { useEffect, useRef } from 'react';

const MIN_FALLBACK_TIMEOUT_MS = 9000;
const FALLBACK_BUFFER_MS = 1500;

const IntroVideo = ({ onComplete }) => {
  const completedRef = useRef(false);
  const fallbackTimerRef = useRef(null);

  const completeIntro = () => {
    if (completedRef.current) {
      return;
    }

    completedRef.current = true;
    onComplete();
  };

  const scheduleFallback = (timeoutMs) => {
    if (fallbackTimerRef.current) {
      window.clearTimeout(fallbackTimerRef.current);
    }

    fallbackTimerRef.current = window.setTimeout(completeIntro, timeoutMs);
  };

  const handleLoadedMetadata = (event) => {
    const durationMs = event.currentTarget.duration * 1000;

    if (Number.isFinite(durationMs) && durationMs > 0) {
      scheduleFallback(Math.max(durationMs + FALLBACK_BUFFER_MS, MIN_FALLBACK_TIMEOUT_MS));
    }
  };

  useEffect(() => {
    scheduleFallback(MIN_FALLBACK_TIMEOUT_MS);

    return () => {
      if (fallbackTimerRef.current) {
        window.clearTimeout(fallbackTimerRef.current);
      }
    };
  }, []);

  return (
    <section
      aria-label="Intro de CoParenting MX"
      className="fixed inset-0 z-[9999] flex min-h-screen items-center justify-center bg-slate-50"
    >
      <video
        autoPlay
        muted
        playsInline
        preload="auto"
        className="h-full max-h-screen w-full max-w-screen object-contain"
        onLoadedMetadata={handleLoadedMetadata}
        onEnded={completeIntro}
        onError={completeIntro}
      >
        <source src="/assets/coparenting-logo-intro.mp4" type="video/mp4" />
      </video>
    </section>
  );
};

export default IntroVideo;
