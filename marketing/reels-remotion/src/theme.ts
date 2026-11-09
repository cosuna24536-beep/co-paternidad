import { loadFont as loadDisplay } from "@remotion/google-fonts/PlusJakartaSans";
import { loadFont as loadUi } from "@remotion/google-fonts/Inter";
import { Easing, interpolate, spring } from "remotion";

export const display = loadDisplay("normal", {
  weights: ["700", "800"],
  subsets: ["latin"],
}).fontFamily;

export const ui = loadUi("normal", {
  weights: ["500", "600", "700"],
  subsets: ["latin"],
}).fontFamily;

export const C = {
  night: "#070B14",
  ink: "#0F172A",
  slate: "#475569",
  mist: "#94A3B8",
  paper: "#F8FAFC",
  blue: "#2F7BFF",
  blueDeep: "#0058BE",
  coral: "#FF7A85",
  green: "#10B981",
  red: "#EF4444",
};

export const FPS = 30;

const clamp = {
  extrapolateLeft: "clamp",
  extrapolateRight: "clamp",
} as const;

export const ease = Easing.bezier(0.16, 1, 0.3, 1);

// 0 -> 1 entre dos frames, con salida suave
export const ramp = (frame: number, from: number, to: number) =>
  interpolate(frame, [from, to], [0, 1], { ...clamp, easing: ease });

// rebote corto para elementos que "aparecen"
export const pop = (frame: number, delay: number, damping = 14) =>
  spring({ frame: frame - delay, fps: FPS, config: { damping, mass: 0.7 } });
