import { AbsoluteFill, useCurrentFrame } from "remotion";
import { C, display, pop, ramp } from "../theme";

export const Pivot: React.FC = () => {
  const frame = useCurrentFrame();
  const l1 = pop(frame, 4, 18);
  const l2 = pop(frame, 12, 18);
  const l3 = pop(frame, 22, 16);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: C.night,
        justifyContent: "center",
        padding: "0 80px 160px",
        fontFamily: display,
        fontWeight: 800,
        fontSize: 150,
        lineHeight: 1.08,
        letterSpacing: -5,
        color: "white",
      }}
    >
      <div style={{ opacity: l1, translate: `0px ${(1 - l1) * 60}px` }}>
        Un chat
      </div>
      <div
        style={{
          opacity: l2,
          translate: `0px ${(1 - l2) * 60}px`,
          color: C.mist,
        }}
      >
        no es una
      </div>
      <div
        style={{
          position: "relative",
          alignSelf: "flex-start",
          marginTop: 14,
          opacity: l3,
          scale: 0.9 + l3 * 0.1,
          transformOrigin: "0% 50%",
        }}
      >
        <div
          style={{
            position: "absolute",
            inset: "8px -28px 0px -28px",
            borderRadius: 28,
            background: `linear-gradient(90deg, ${C.blue}, ${C.coral})`,
            scale: `${ramp(frame, 24, 42)} 1`,
            transformOrigin: "0% 50%",
          }}
        />
        <span style={{ position: "relative" }}>agenda.</span>
      </div>
    </AbsoluteFill>
  );
};
