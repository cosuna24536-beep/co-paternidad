import { linearTiming, TransitionSeries } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";
import { slide } from "@remotion/transitions/slide";
import { AbsoluteFill, Audio, Sequence } from "remotion";
import { Cta } from "./scenes/Cta";
import { FEATURE_LEN, Features } from "./scenes/Features";
import { Hook } from "./scenes/Hook";
import { Pivot } from "./scenes/Pivot";

const HOOK = 100;
const PIVOT = 72;
const FEATURES = FEATURE_LEN * 3;
const CTA = 105;
const T = 10;

export const REEL_CHAT_DURATION = HOOK + PIVOT + FEATURES + CTA - T * 3;

const featuresAt = HOOK + PIVOT - T * 2;

const Sfx: React.FC<{ at: number; name: string; volume?: number }> = ({
  at,
  name,
  volume = 0.5,
}) => (
  <Sequence from={at} layout="none">
    <Audio src={`https://remotion.media/${name}.wav`} volume={volume} />
  </Sequence>
);

export const ReelChat: React.FC = () => (
  <AbsoluteFill>
    <TransitionSeries>
      <TransitionSeries.Sequence name="Gancho" durationInFrames={HOOK}>
        <Hook />
      </TransitionSeries.Sequence>
      <TransitionSeries.Transition
        presentation={fade()}
        timing={linearTiming({ durationInFrames: T })}
      />
      <TransitionSeries.Sequence name="Giro" durationInFrames={PIVOT}>
        <Pivot />
      </TransitionSeries.Sequence>
      <TransitionSeries.Transition
        presentation={slide({ direction: "from-bottom" })}
        timing={linearTiming({ durationInFrames: T })}
      />
      <TransitionSeries.Sequence name="Funciones" durationInFrames={FEATURES}>
        <Features />
      </TransitionSeries.Sequence>
      <TransitionSeries.Transition
        presentation={fade()}
        timing={linearTiming({ durationInFrames: T })}
      />
      <TransitionSeries.Sequence name="Cierre" durationInFrames={CTA}>
        <Cta />
      </TransitionSeries.Sequence>
    </TransitionSeries>

    {[0, 14, 28, 42].map((at) => (
      <Sfx key={at} at={at} name="switch" volume={0.35} />
    ))}
    <Sfx at={HOOK - T} name="whoosh" />
    <Sfx at={featuresAt} name="whoosh" />
    <Sfx at={featuresAt + FEATURE_LEN} name="page-turn" volume={0.4} />
    <Sfx at={featuresAt + FEATURE_LEN * 2} name="page-turn" volume={0.4} />
    <Sfx at={featuresAt + FEATURES - T + 8} name="ding" volume={0.4} />
  </AbsoluteFill>
);
