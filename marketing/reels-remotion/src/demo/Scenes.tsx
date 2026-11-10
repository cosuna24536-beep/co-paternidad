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
      <Ring x={72} y={1064} w={778} h={198} at={50} radius={52} />
      <Tap x={460} y={1165} at={HOME_TAP} />
    </Phone>
  </Stage>
);

const WEEK_ROWS = [545, 673, 802, 931, 1061];

export const CalendarScene: React.FC = () => {
  const frame = useCurrentFrame();
  return (
    <Stage a="El calendario sabe" b="a quién le toca." color={C.coral}>
      <Phone
        screen="calendar"
        cam={[
          [0, 0.92, 461, 700],
          [40, 0.92, 461, 700],
          [58, 1.1, 461, 330],
          [84, 1.14, 461, 330],
        ]}
      >
        {WEEK_ROWS.map((top, i) => (
          <div
            key={top}
            style={{
              position: "absolute",
              left: 12,
              top,
              width: 898,
              height: 122,
              borderRadius: 34,
              backgroundColor: i % 2 === 0 ? C.coral : C.blue,
              opacity: 0.26,
              scale: `${ramp(frame, 6 + i * 5, 20 + i * 5)} 1`,
              transformOrigin: "0% 50%",
            }}
          />
        ))}
        <Ring x={8} y={214} w={906} h={100} at={50} radius={26} />
        <Tap x={770} y={262} at={CAL_TAP} />
      </Phone>
    </Stage>
  );
};

const fieldCover: React.CSSProperties = {
  position: "absolute",
  left: 176,
  width: 570,
  backgroundColor: "white",
  fontFamily: ui,
  fontWeight: 600,
  fontSize: 42,
  color: C.ink,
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
        screen="expense"
        cam={[
          [0, 0.98, 461, 990],
          [92, 1.08, 461, 1010],
        ]}
      >
        {frame >= 8 && (
          <div style={{ ...fieldCover, top: 632, height: 84 }}>
            {typed(frame, "Uniforme escolar", 8, 26)}
            {frame < 30 && <Caret color={C.blueDeep} />}
          </div>
        )}
        {frame >= 30 && (
          <div style={{ ...fieldCover, top: 958, height: 86 }}>
            {typed(frame, "$850.00", 32, 42)}
            {frame < EXP_TAPS[0] && <Caret color={C.blueDeep} />}
          </div>
        )}
        <div
          style={{
            position: "absolute",
            left: 184,
            top: 1272,
            padding: "12px 26px",
            borderRadius: 30,
            backgroundColor: "#DCFCE7",
            color: "#047857",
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
            left: 540,
            top: 1343,
            width: 200,
            height: 105,
            borderRadius: 30,
            backgroundColor: "white",
            opacity: saved * 0.35,
          }}
        />
        <Tap x={293} y={1221} at={EXP_TAPS[0]} />
        <Tap x={640} y={1395} at={EXP_TAPS[1]} />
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
          [0, 1.1, 461, 1480],
          [AI_SEND, 1.1, 461, 1480],
          [AI_SEND + 18, 1.0, 461, 860],
          [146, 1.06, 461, 900],
        ]}
      >
        {frame >= 4 && (
          <div
            style={{
              position: "absolute",
              left: 62,
              top: 1582,
              width: 690,
              height: 82,
              backgroundColor: "#21293e",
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
            top: 712,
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
              top: 900,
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
            top: 900,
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
          y={888}
          w={799}
          h={356}
          at={AI_SEND + 50}
          radius={46}
          color={C.green}
        />
        <Tap x={840} y={1620} at={AI_SEND} />
      </Phone>
    </Stage>
  );
};
