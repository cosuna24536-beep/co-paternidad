import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { C, display, pop, ui } from "../theme";

export const Cta: React.FC = () => {
  const frame = useCurrentFrame();
  const logo = pop(frame, 4, 12);
  const h1 = pop(frame, 12, 18);
  const h2 = pop(frame, 18, 18);
  const pill = pop(frame, 30, 16);
  const badge = pop(frame, 38, 12);

  return (
    <AbsoluteFill style={{ backgroundColor: C.night, overflow: "hidden" }}>
      <div
        style={{
          position: "absolute",
          width: 1100,
          height: 1100,
          borderRadius: 550,
          left: -420,
          top: -260 + frame * 1.2,
          background: C.blue,
          opacity: 0.55,
          filter: "blur(180px)",
        }}
      />
      <div
        style={{
          position: "absolute",
          width: 1000,
          height: 1000,
          borderRadius: 500,
          right: -420,
          bottom: 60 + frame * 1.2,
          background: C.coral,
          opacity: 0.5,
          filter: "blur(180px)",
        }}
      />
      <AbsoluteFill style={{ padding: "330px 80px 0", color: "white" }}>
        <div
          style={{
            width: 210,
            height: 210,
            borderRadius: 56,
            backgroundColor: "white",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            boxShadow: "0 30px 70px rgba(0,0,0,0.35)",
            scale: logo,
            rotate: `${(1 - logo) * -18}deg`,
          }}
        >
          <Img src={staticFile("brand-mark.png")} style={{ width: 176 }} />
        </div>
        <div
          style={{
            marginTop: 70,
            fontFamily: display,
            fontWeight: 800,
            fontSize: 150,
            lineHeight: 1.03,
            letterSpacing: -5,
          }}
        >
          <div style={{ opacity: h1, translate: `0px ${(1 - h1) * 60}px` }}>
            Una agenda,
          </div>
          <div style={{ opacity: h2, translate: `0px ${(1 - h2) * 60}px` }}>
            dos hogares.
          </div>
        </div>
        <div
          style={{
            marginTop: 50,
            fontFamily: ui,
            fontWeight: 600,
            fontSize: 48,
            opacity: pill,
            translate: `0px ${(1 - pill) * 30}px`,
          }}
        >
          CoParenting MX
          <div style={{ marginTop: 10, fontWeight: 500, opacity: 0.8 }}>
            Gratis para empezar. Sin anuncios.
          </div>
        </div>
        <Img
          src={staticFile("badge-google-play.png")}
          style={{
            marginTop: 70,
            width: 520,
            scale: badge,
            transformOrigin: "0% 50%",
          }}
        />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};
