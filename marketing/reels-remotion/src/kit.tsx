import { linearTiming, TransitionSeries } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";
import {
  AbsoluteFill,
  Img,
  Sequence,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { Sfx, Vo } from "./audio";
import { Cta } from "./scenes/Cta";
import { C, display, FPS, pop, ramp, ui } from "./theme";
import vo from "./vo.json";

// Plantilla de reel: gancho oscuro + pasos en teléfono claro + cierre.
// Cada escena dura lo que dura su frase de narración (src/vo.json).

export type VoKey = keyof typeof vo;
export type Step = {
  a: string;
  b: string;
  color: string;
  Body: React.FC;
  vo: VoKey;
};
export type ReelDef = {
  hook: { lines: string[]; bubbles: string[]; vo: VoKey };
  steps: Step[];
  cta: VoKey;
};

// Captura real (1080x2340) a pantalla completa dentro del teléfono, con
// paneo vertical lento. from/to son objectPosition Y en %; >=32 oculta la
// barra de estado de Android.
export const shot = (src: string, from = 36, to = from + 12): React.FC => {
  const Shot: React.FC = () => {
    const frame = useCurrentFrame();
    const y = from + (to - from) * ramp(frame, 6, 150);
    return (
      <AbsoluteFill>
        <Img
          src={staticFile(`screens-v2/${src}`)}
          style={{
            width: "100%",
            height: "100%",
            objectFit: "cover",
            objectPosition: `center ${y}%`,
          }}
        />
      </AbsoluteFill>
    );
  };
  return Shot;
};

const T = 10;
const BUBBLE_STEP = 7;
const PREFILL = 44;
const ROW = 148;
const HEAD_AT = 14;

const Hook: React.FC<ReelDef["hook"]> = ({ lines, bubbles }) => {
  const frame = useCurrentFrame();
  const focus = ramp(frame, HEAD_AT, HEAD_AT + 14);
  return (
    <AbsoluteFill style={{ backgroundColor: C.night }}>
      <AbsoluteFill
        style={{
          opacity: 1 - focus * 0.72,
          filter: `blur(${focus * 7}px)`,
          scale: 1 + focus * 0.06,
        }}
      >
        {Array.from({ length: 30 }, (_, i) => {
          const mine = i % 2 === 1;
          const t = frame + PREFILL;
          const y = 1380 - (t / BUBBLE_STEP - i) * ROW;
          if (t < i * BUBBLE_STEP || y < -ROW) return null;
          return (
            <div
              key={i}
              style={{
                position: "absolute",
                top: y,
                left: mine ? undefined : 70,
                right: mine ? 70 : undefined,
                scale: pop(t, i * BUBBLE_STEP),
                transformOrigin: mine ? "100% 100%" : "0% 100%",
                backgroundColor: mine ? C.blueDeep : "#1B2434",
                color: "white",
                fontFamily: ui,
                fontWeight: 500,
                fontSize: 46,
                padding: "30px 40px",
                borderRadius: 40,
                borderBottomRightRadius: mine ? 10 : 40,
                borderBottomLeftRadius: mine ? 40 : 10,
              }}
            >
              {bubbles[i % bubbles.length]}
            </div>
          );
        })}
      </AbsoluteFill>
      <AbsoluteFill
        style={{
          background:
            "radial-gradient(ellipse 90% 45% at 50% 46%, rgba(7,11,20,0.94) 0%, rgba(7,11,20,0.55) 60%, rgba(7,11,20,0) 100%)",
          opacity: focus,
        }}
      />
      <AbsoluteFill
        style={{
          justifyContent: "center",
          padding: "0 80px 160px",
          fontFamily: display,
          fontWeight: 800,
          fontSize: 132,
          lineHeight: 1.04,
          letterSpacing: -4,
          color: "white",
        }}
      >
        {lines.map((line, i) => {
          const p = pop(frame, HEAD_AT + i * 6, 18);
          return (
            <div
              key={line}
              style={{
                opacity: p,
                translate: `0px ${(1 - p) * 70}px`,
                color: i === lines.length - 1 ? C.coral : "white",
              }}
            >
              {line}
            </div>
          );
        })}
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

const Title: React.FC<{ step: Step; len: number }> = ({ step, len }) => {
  const frame = useCurrentFrame();
  const inA = pop(frame, 2, 18);
  const inB = pop(frame, 8, 18);
  return (
    <div
      style={{
        position: "absolute",
        top: 250,
        left: 80,
        fontFamily: display,
        fontWeight: 800,
        fontSize: 124,
        lineHeight: 1.04,
        letterSpacing: -4.5,
        color: C.ink,
        opacity: 1 - ramp(frame, len - 8, len),
      }}
    >
      <div style={{ opacity: inA, translate: `0px ${(1 - inA) * 50}px` }}>
        {step.a}
      </div>
      <div
        style={{
          opacity: inB,
          translate: `0px ${(1 - inB) * 50}px`,
          color: step.color,
        }}
      >
        {step.b}
      </div>
    </div>
  );
};

const Screen: React.FC<{ len: number; children: React.ReactNode }> = ({
  len,
  children,
}) => {
  const frame = useCurrentFrame();
  const enter = ramp(frame, 0, 12);
  const out = ramp(frame, len - 8, len);
  return (
    <AbsoluteFill
      style={{
        padding: "110px 44px 0",
        fontFamily: ui,
        color: C.ink,
        opacity: enter - out,
        translate: `${(1 - enter) * 90 - out * 90}px 0px`,
      }}
    >
      {children}
    </AbsoluteFill>
  );
};

const Steps: React.FC<{ steps: Step[]; lens: number[]; at: number[] }> = ({
  steps,
  lens,
  at,
}) => {
  const frame = useCurrentFrame();
  const rise = pop(frame, 0, 20);
  return (
    <AbsoluteFill
      style={{
        background: `linear-gradient(170deg, ${C.paper} 0%, #DCE8FF 100%)`,
      }}
    >
      {steps.map((step, i) => (
        <Sequence
          key={step.vo}
          from={at[i]}
          durationInFrames={lens[i]}
          layout="none"
        >
          <Title step={step} len={lens[i]} />
        </Sequence>
      ))}
      <div
        style={{
          position: "absolute",
          left: 130,
          top: 600,
          width: 820,
          height: 1500,
          borderRadius: 96,
          backgroundColor: C.ink,
          padding: 16,
          boxShadow: "0 50px 120px rgba(15,23,42,0.35)",
          translate: `0px ${(1 - rise) * 700}px`,
        }}
      >
        <div
          style={{
            position: "relative",
            width: "100%",
            height: "100%",
            borderRadius: 82,
            overflow: "hidden",
            backgroundColor: "#F1F5F9",
          }}
        >
          <div
            style={{
              position: "absolute",
              top: 30,
              left: "50%",
              marginLeft: -17,
              width: 34,
              height: 34,
              borderRadius: 17,
              backgroundColor: C.ink,
              zIndex: 2,
            }}
          />
          {steps.map(({ vo: key, Body }, i) => (
            <Sequence key={key} from={at[i]} durationInFrames={lens[i]}>
              <Screen len={lens[i]}>
                <Body />
              </Screen>
            </Sequence>
          ))}
        </div>
      </div>
    </AbsoluteFill>
  );
};

const frames = (key: VoKey) => Math.ceil(vo[key] * FPS);

export const makeReel = ({ hook, steps, cta }: ReelDef) => {
  const hookLen = Math.max(84, frames(hook.vo) + 28);
  const lens = steps.map((s) => Math.max(70, frames(s.vo) + 18));
  const at = lens.map((_, i) => lens.slice(0, i).reduce((a, b) => a + b, 0));
  const stepsLen = lens.reduce((a, b) => a + b, 0);
  const ctaLen = Math.max(100, frames(cta) + 28);
  const stepsAt = hookLen - T;
  const ctaAt = stepsAt + stepsLen - T;

  const Reel: React.FC = () => (
    <AbsoluteFill>
      <TransitionSeries>
        <TransitionSeries.Sequence name="Gancho" durationInFrames={hookLen}>
          <Hook {...hook} />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition
          presentation={fade()}
          timing={linearTiming({ durationInFrames: T })}
        />
        <TransitionSeries.Sequence name="Pasos" durationInFrames={stepsLen}>
          <Steps steps={steps} lens={lens} at={at} />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition
          presentation={fade()}
          timing={linearTiming({ durationInFrames: T })}
        />
        <TransitionSeries.Sequence name="Cierre" durationInFrames={ctaLen}>
          <Cta />
        </TransitionSeries.Sequence>
      </TransitionSeries>

      {[0, 14, 28].map((f) => (
        <Sfx key={f} at={f} name="switch" volume={0.25} />
      ))}
      <Sfx at={stepsAt} name="whoosh" volume={0.3} />
      {at.slice(1).map((f) => (
        <Sfx key={f} at={stepsAt + f} name="page-turn" volume={0.3} />
      ))}
      <Sfx at={ctaAt + 8} name="ding" volume={0.25} />

      <Vo at={10} name={hook.vo} />
      {steps.map((s, i) => (
        <Vo key={s.vo} at={stepsAt + at[i] + (i === 0 ? 12 : 6)} name={s.vo} />
      ))}
      <Vo at={ctaAt + 12} name={cta} />
    </AbsoluteFill>
  );

  return { Reel, duration: ctaAt + ctaLen };
};
