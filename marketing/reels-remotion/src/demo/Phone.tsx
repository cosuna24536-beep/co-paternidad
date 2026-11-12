import {
  AbsoluteFill,
  Img,
  interpolate,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { C, display, ease, pop, ramp } from "../theme";

// Las capturas miden 922x2000; todas las coordenadas de overlays usan ese espacio.
export const SHOT_W = 922;
export const SHOT_H = 2000;
const BEZEL = 18;
const TARGET_Y = 1180;

// [frame, escala, focoX, focoY]
export type CamKey = [number, number, number, number];

const track = (frame: number, keys: CamKey[], index: 1 | 2 | 3) =>
  keys.length === 1
    ? keys[0][index]
    : interpolate(
        frame,
        keys.map((k) => k[0]),
        keys.map((k) => k[index]),
        { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: ease },
      );

export const Phone: React.FC<{
  screen: string;
  cam: CamKey[];
  children?: React.ReactNode;
}> = ({ screen, cam, children }) => {
  const frame = useCurrentFrame();
  const s = track(frame, cam, 1);
  const fx = track(frame, cam, 2);
  const fy = track(frame, cam, 3);
  const rise = pop(frame, 0, 20);
  return (
    <div
      style={{
        position: "absolute",
        left: 0,
        top: 0,
        width: SHOT_W + BEZEL * 2,
        height: SHOT_H + BEZEL * 2,
        padding: BEZEL,
        borderRadius: 112,
        backgroundColor: "#1A2233",
        boxShadow:
          "0 0 0 3px rgba(255,255,255,0.08), 0 60px 160px rgba(47,123,255,0.35)",
        transformOrigin: "0 0",
        translate: `${540 - (fx + BEZEL) * s}px ${
          TARGET_Y - (fy + BEZEL) * s + (1 - rise) * 900
        }px`,
        scale: s,
      }}
    >
      <div
        style={{
          position: "relative",
          width: SHOT_W,
          height: SHOT_H,
          borderRadius: 96,
          overflow: "hidden",
        }}
      >
        <Img
          src={staticFile(`screens-v2/${screen}.png`)}
          style={{ width: SHOT_W, height: SHOT_H }}
        />
        {children}
      </div>
    </div>
  );
};

export const Tap: React.FC<{ x: number; y: number; at: number }> = ({
  x,
  y,
  at,
}) => {
  const frame = useCurrentFrame();
  const arrive = ramp(frame, at - 10, at);
  const leave = ramp(frame, at + 8, at + 18);
  const ripple = ramp(frame, at, at + 16);
  return (
    <>
      <div
        style={{
          position: "absolute",
          left: x - 90,
          top: y - 90,
          width: 180,
          height: 180,
          borderRadius: 90,
          border: `8px solid ${C.blue}`,
          opacity: frame < at ? 0 : 1 - ripple,
          scale: 0.3 + ripple * 0.9,
        }}
      />
      <div
        style={{
          position: "absolute",
          left: x - 34,
          top: y - 34,
          width: 68,
          height: 68,
          borderRadius: 34,
          backgroundColor: "rgba(255,255,255,0.92)",
          border: "5px solid rgba(15,23,42,0.35)",
          boxShadow: "0 10px 24px rgba(0,0,0,0.35)",
          opacity: arrive - leave,
          translate: `${(1 - arrive) * 60}px ${(1 - arrive) * 90}px`,
          scale: 1 - ramp(frame, at - 2, at + 3) * 0.25 + leave * 0.25,
        }}
      />
    </>
  );
};

export const Ring: React.FC<{
  x: number;
  y: number;
  w: number;
  h: number;
  at: number;
  radius?: number;
  color?: string;
}> = ({ x, y, w, h, at, radius = 40, color = C.coral }) => {
  const frame = useCurrentFrame();
  const p = pop(frame, at, 13);
  return (
    <div
      style={{
        position: "absolute",
        left: x,
        top: y,
        width: w,
        height: h,
        borderRadius: radius,
        border: `8px solid ${color}`,
        boxShadow: `0 0 50px ${color}`,
        opacity: Math.min(1, p * 1.4),
        scale: 1.12 - p * 0.12,
      }}
    />
  );
};

export const typed = (frame: number, text: string, from: number, to: number) =>
  text.slice(
    0,
    Math.round(
      interpolate(frame, [from, to], [0, text.length], {
        extrapolateLeft: "clamp",
        extrapolateRight: "clamp",
      }),
    ),
  );

export const Caret: React.FC<{ color: string }> = ({ color }) => {
  const frame = useCurrentFrame();
  return (
    <span
      style={{
        display: "inline-block",
        width: 4,
        height: "1.1em",
        marginLeft: 4,
        verticalAlign: "text-bottom",
        backgroundColor: color,
        opacity: frame % 16 < 9 ? 1 : 0,
      }}
    />
  );
};

export const Stage: React.FC<{
  a: string;
  b: string;
  color: string;
  children: React.ReactNode;
}> = ({ a, b, color, children }) => {
  const frame = useCurrentFrame();
  const inA = pop(frame, 3, 18);
  const inB = pop(frame, 9, 18);
  return (
    <AbsoluteFill style={{ backgroundColor: C.night, overflow: "hidden" }}>
      <div
        style={{
          position: "absolute",
          width: 1200,
          height: 1200,
          left: -60,
          top: 700,
          borderRadius: 600,
          background: color,
          opacity: 0.22,
          filter: "blur(200px)",
        }}
      />
      {children}
      <div
        style={{
          position: "absolute",
          inset: "0 0 auto 0",
          height: 640,
          background: `linear-gradient(${C.night} 0%, ${C.night} 58%, rgba(7,11,20,0) 100%)`,
        }}
      />
      <div
        style={{
          position: "absolute",
          top: 215,
          left: 80,
          right: 80,
          fontFamily: display,
          fontWeight: 800,
          fontSize: 98,
          lineHeight: 1.06,
          letterSpacing: -3.5,
          color: "white",
        }}
      >
        <div style={{ opacity: inA, translate: `0px ${(1 - inA) * 50}px` }}>
          {a}
        </div>
        <div
          style={{ opacity: inB, translate: `0px ${(1 - inB) * 50}px`, color }}
        >
          {b}
        </div>
      </div>
    </AbsoluteFill>
  );
};
