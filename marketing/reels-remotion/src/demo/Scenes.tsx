import { useCurrentFrame } from "remotion";
import { C, pop, ramp, ui } from "../theme";
import { Caret, Phone, Ring, Stage, Tap, typed } from "./Phone";

export const HOME_TAP = 84;
export const CAL_TAP = 66;
export const EXP_TAPS = [46, 70];
export const AI_SEND = 36;

export const HomeScene: React.FC = () => (
  <Stage a="¿Compartes crianza?" b="Organízala fácil." color={C.blue}>
    <Phone
      screen="home"
      cam={[
        [0, 0.66, 461, 1000],
        [34, 0.66, 461, 1000],
        [58, 1.1, 461, 1150],
        [104, 1.17, 461, 1150],
      ]}
    >
      <Ring x={72} y={1130} w={778} h={168} at={50} radius={44} />
      <Tap x={460} y={1208} at={HOME_TAP} />
    </Phone>
  </Stage>
);

const WEEK_ROWS = [593, 683, 773, 863, 953];

export const CalendarScene: React.FC = () => {
  const frame = useCurrentFrame();
  return (
    <Stage a="El calendario sabe" b="a quién le toca." color={C.coral}>
      <Phone
        screen="calendar"
        cam={[
          [0, 0.92, 461, 700],
          [40, 0.92, 461, 700],
          [58, 1.1, 461, 292],
          [84, 1.14, 461, 292],
        ]}
      >
        {WEEK_ROWS.map((top, i) => (
          <div
            key={top}
            style={{
              position: "absolute",
              left: 64,
              top,
              width: 794,
              height: 86,
              borderRadius: 28,
              backgroundColor: i % 2 === 0 ? C.coral : C.blue,
              opacity: 0.26,
              scale: `${ramp(frame, 6 + i * 5, 20 + i * 5)} 1`,
              transformOrigin: "0% 50%",
            }}
          />
        ))}
        <Ring x={70} y={248} w={784} h={88} at={50} radius={26} />
        <Tap x={782} y={292} at={CAL_TAP} />
      </Phone>
    </Stage>
  );
};

const fieldCover: React.CSSProperties = {
  position: "absolute",
  left: 186,
  width: 540,
  backgroundColor: "#2A2F3A",
  borderRadius: 18,
  fontFamily: ui,
  fontWeight: 600,
  fontSize: 42,
  color: "#E5EAF2",
  display: "flex",
  alignItems: "center",
  paddingLeft: 8,
};

export const ExpenseScene: React.FC = () => {
  const frame = useCurrentFrame();
  const attached = pop(frame, EXP_TAPS[0] + 4, 13);
  const saved = ramp(frame, EXP_TAPS[1], EXP_TAPS[1] + 5);
  return (
    <Stage a="Cada gasto," b="con comprobante." color={C.green}>
      <Phone
        screen="expense-form"
        cam={[
          [0, 0.98, 461, 990],
          [92, 1.08, 461, 1010],
        ]}
      >
        {frame >= 8 && (
          <div style={{ ...fieldCover, top: 450, height: 80 }}>
            {typed(frame, "Uniforme escolar", 8, 26)}
            {frame < 30 && <Caret color={C.blue} />}
          </div>
        )}
        {frame >= 30 && (
          <div style={{ ...fieldCover, top: 768, height: 80 }}>
            {typed(frame, "$850.00", 32, 42)}
            {frame < EXP_TAPS[0] && <Caret color={C.blue} />}
          </div>
        )}
        <div
          style={{
            position: "absolute",
            left: 184,
            top: 1482,
            padding: "12px 26px",
            borderRadius: 30,
            backgroundColor: "#0B3B2E",
            color: "#34D399",
            fontFamily: ui,
            fontWeight: 700,
            fontSize: 30,
            scale: attached,
            transformOrigin: "0% 50%",
          }}
        >
          Comprobante adjunto
        </div>
        <div
          style={{
            position: "absolute",
            left: 556,
            top: 1545,
            width: 205,
            height: 102,
            borderRadius: 34,
            backgroundColor: "white",
            opacity: saved * 0.25,
          }}
        />
        <Tap x={285} y={1422} at={EXP_TAPS[0]} />
        <Tap x={657} y={1595} at={EXP_TAPS[1]} />
      </Phone>
    </Stage>
  );
};

const DRAFT = "Otra vez llegas tarde. Siempre es lo mismo.";

export const AssistantScene: React.FC = () => {
  const frame = useCurrentFrame();
  const sent = pop(frame, AI_SEND + 4, 15);
  const dots = frame >= AI_SEND + 14 && frame < AI_SEND + 28;
  const reply = pop(frame, AI_SEND + 28, 14);
  return (
    <Stage a="Mensajes difíciles," b="en tono neutral." color={C.blue}>
      <Phone
        screen="assistant"
        cam={[
          [0, 1.1, 461, 1460],
          [AI_SEND, 1.1, 461, 1460],
          [AI_SEND + 18, 1.0, 461, 940],
          [146, 1.06, 461, 980],
        ]}
      >
        {frame >= 4 && (
          <div
            style={{
              position: "absolute",
              left: 70,
              top: 1446,
              width: 660,
              height: 80,
              borderRadius: 40,
              backgroundColor: "#1C2433",
              color: "#E1E6EC",
              fontFamily: ui,
              fontWeight: 500,
              fontSize: 32,
              display: "flex",
              alignItems: "center",
              paddingLeft: 16,
              whiteSpace: "nowrap",
              overflow: "hidden",
            }}
          >
            {frame < AI_SEND + 2 ? typed(frame, DRAFT, 4, 30) : ""}
            <Caret color={C.blue} />
          </div>
        )}
        <div
          style={{
            position: "absolute",
            right: 38,
            top: 790,
            maxWidth: 640,
            padding: "28px 34px",
            borderRadius: 36,
            borderBottomRightRadius: 10,
            backgroundColor: C.blue,
            color: "white",
            fontFamily: ui,
            fontWeight: 500,
            fontSize: 36,
            lineHeight: 1.3,
            scale: sent,
            transformOrigin: "100% 100%",
          }}
        >
          {DRAFT}
        </div>
        {dots && (
          <div
            style={{
              position: "absolute",
              left: 38,
              top: 970,
              display: "flex",
              gap: 14,
              padding: "30px 36px",
              borderRadius: 36,
              backgroundColor: "#14192c",
              border: "2px solid #262b3e",
            }}
          >
            {[0, 1, 2].map((i) => (
              <div
                key={i}
                style={{
                  width: 20,
                  height: 20,
                  borderRadius: 10,
                  backgroundColor: "#94A3B8",
                  opacity: 0.35 + 0.65 * Math.abs(Math.sin(frame / 4 + i)),
                }}
              />
            ))}
          </div>
        )}
        <div
          style={{
            position: "absolute",
            left: 38,
            top: 970,
            width: 775,
            padding: "36px 40px",
            borderRadius: 36,
            backgroundColor: "#14192c",
            border: "2px solid #262b3e",
            color: "#E1E6EC",
            fontFamily: ui,
            fontWeight: 500,
            fontSize: 36,
            lineHeight: 1.3,
            opacity: reply,
            scale: 0.9 + reply * 0.1,
            transformOrigin: "0% 0%",
          }}
        >
          <div style={{ fontSize: 28, color: C.green, fontWeight: 700 }}>
            Sugerencia en tono neutral
          </div>
          <div style={{ marginTop: 12, fontSize: 42, fontWeight: 600 }}>
            ¿Podemos confirmar la hora de entrega del viernes?
          </div>
          <div
            style={{
              marginTop: 26,
              display: "inline-block",
              padding: "12px 26px",
              borderRadius: 18,
              backgroundColor: "#3B1D8F",
              color: "#C4A6FF",
              fontSize: 30,
              fontWeight: 600,
            }}
          >
            Insertar en chat
          </div>
        </div>
        <Ring
          x={26}
          y={958}
          w={799}
          h={356}
          at={AI_SEND + 50}
          radius={46}
          color={C.green}
        />
        <Tap x={840} y={1463} at={AI_SEND} />
      </Phone>
    </Stage>
  );
};
