import { AbsoluteFill, useCurrentFrame } from "remotion";
import { C, display, pop, ramp, ui } from "../theme";

const MESSAGES = [
  "¿A qué hora lo recoges?",
  "Te mandé el recibo ayer",
  "¿Cuál recibo?",
  "Quedamos el viernes",
  "Yo entendí sábado",
  "Foto_2041.jpg",
  "¿Y la cita del pediatra?",
  "Búscalo más arriba",
  "No lo encuentro",
  "¿Pagaste el uniforme?",
  "Eso ya lo hablamos",
  "¿Cuándo?",
  "Hace como 300 mensajes",
  "...",
];

const STEP = 7;
const PREFILL = 44;
const ROW = 148;
const HEADLINE_AT = 16;
const WORDS = [["¿Dónde", "quedó"], ["lo que"], ["acordamos?"]];

export const Hook: React.FC = () => {
  const frame = useCurrentFrame();
  const focus = ramp(frame, HEADLINE_AT, HEADLINE_AT + 14);
  let wordIndex = 0;

  return (
    <AbsoluteFill style={{ backgroundColor: C.night }}>
      <AbsoluteFill
        style={{
          opacity: 1 - focus * 0.72,
          filter: `blur(${focus * 7}px)`,
          scale: 1 + focus * 0.06,
        }}
      >
        {Array.from({ length: 22 }, (_, i) => {
          const text = MESSAGES[i % MESSAGES.length];
          const mine = i % 2 === 1;
          const t = frame + PREFILL;
          const y = 1380 - (t / STEP - i) * ROW;
          if (t < i * STEP || y < -ROW) return null;
          return (
            <div
              key={i}
              style={{
                position: "absolute",
                top: y,
                left: mine ? undefined : 70,
                right: mine ? 70 : undefined,
                scale: pop(t, i * STEP),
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
              {text}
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
        {WORDS.map((line, li) => (
          <div key={li} style={{ display: "flex", gap: 32 }}>
            {line.map((word) => {
              const p = pop(frame, HEADLINE_AT + wordIndex++ * 4, 18);
              return (
                <span
                  key={word}
                  style={{
                    opacity: p,
                    translate: `0px ${(1 - p) * 70}px`,
                    color: li === 2 ? C.coral : "white",
                  }}
                >
                  {word}
                </span>
              );
            })}
          </div>
        ))}
      </AbsoluteFill>
    </AbsoluteFill>
  );
};
