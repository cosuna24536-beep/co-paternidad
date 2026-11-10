import { linearTiming, TransitionSeries } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";
import { slide } from "@remotion/transitions/slide";
import { AbsoluteFill } from "remotion";
import { Sfx, Vo } from "./audio";
import { Cta } from "./scenes/Cta";
import { FEATURE_LEN, Features } from "./scenes/Features";
import { Hook } from "./scenes/Hook";
import { Pivot } from "./scenes/Pivot";

const HOOK = 100;
const PIVOT = 72;
const FEATURES = FEATURE_LEN * 3;
const CTA = 115;
const T = 10;

export const REEL_CHAT_DURATION = HOOK + PIVOT + FEATURES + CTA - T * 3;

const featuresAt = HOOK + PIVOT - T * 2;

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
      <Sfx key={at} at={at} name="switch" volume={0.25} />
    ))}
    <Sfx at={HOOK - T} name="whoosh" volume={0.3} />
    <Sfx at={featuresAt} name="whoosh" volume={0.3} />
    <Sfx at={featuresAt + FEATURE_LEN} name="page-turn" volume={0.3} />
    <Sfx at={featuresAt + FEATURE_LEN * 2} name="page-turn" volume={0.3} />
    <Sfx at={featuresAt + FEATURES - T + 8} name="ding" volume={0.25} />

    <Vo at={18} name="r1_1" />
    <Vo at={HOOK - T + 6} name="r1_2" />
    <Vo at={featuresAt + 8} name="r1_3" />
    <Vo at={featuresAt + FEATURE_LEN + 6} name="r1_4" />
    <Vo at={featuresAt + FEATURE_LEN * 2 + 6} name="r1_5" />
    <Vo at={featuresAt + FEATURES - T + 12} name="r2_5" />
  </AbsoluteFill>
);
