import { linearTiming, TransitionSeries } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";
import { AbsoluteFill } from "remotion";
import { Sfx, Vo } from "./audio";
import {
  AI_SEND,
  AssistantScene,
  CAL_TAP,
  CalendarScene,
  EXP_TAPS,
  ExpenseScene,
  HOME_TAP,
  HomeScene,
} from "./demo/Scenes";
import { Cta } from "./scenes/Cta";

const T = 10;
const SCENES = [
  { name: "Inicio", len: 100, Scene: HomeScene, vo: "r2_1" },
  { name: "Calendario", len: 106, Scene: CalendarScene, vo: "r2_2" },
  { name: "Gasto", len: 106, Scene: ExpenseScene, vo: "r2_3" },
  { name: "Asistente", len: 178, Scene: AssistantScene, vo: "r2_4" },
  { name: "Cierre", len: 115, Scene: Cta, vo: "r2_5" },
] as const;

const starts = SCENES.map((_, i) =>
  SCENES.slice(0, i).reduce((sum, s) => sum + s.len - T, 0),
);

export const REEL_DEMO_DURATION =
  SCENES.reduce((sum, s) => sum + s.len, 0) - T * (SCENES.length - 1);

const taps = [
  starts[0] + HOME_TAP,
  starts[1] + CAL_TAP,
  ...EXP_TAPS.map((t) => starts[2] + t),
  starts[3] + AI_SEND,
];

export const ReelDemo: React.FC = () => (
  <AbsoluteFill>
    <TransitionSeries>
      {SCENES.flatMap(({ name, len, Scene }, i) => [
        i > 0 && (
          <TransitionSeries.Transition
            key={`t${name}`}
            presentation={fade()}
            timing={linearTiming({ durationInFrames: T })}
          />
        ),
        <TransitionSeries.Sequence
          key={name}
          name={name}
          durationInFrames={len}
        >
          <Scene />
        </TransitionSeries.Sequence>,
      ])}
    </TransitionSeries>

    {SCENES.map(({ vo }, i) => (
      <Vo key={vo} at={starts[i] + 8} name={vo} />
    ))}
    {starts.slice(1).map((at) => (
      <Sfx key={at} at={at} name="whoosh" volume={0.3} />
    ))}
    {taps.map((at) => (
      <Sfx key={at} at={at} name="mouse-click" volume={0.5} />
    ))}
    <Sfx at={starts[3] + AI_SEND + 40} name="ding" volume={0.3} />
  </AbsoluteFill>
);
