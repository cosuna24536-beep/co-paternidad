import {
  AbsoluteFill,
  interpolate,
  Sequence,
  useCurrentFrame,
} from "remotion";
import { C, display, pop, ramp, ui } from "../theme";

export const FEATURE_LEN = 84;

const card: React.CSSProperties = {
  backgroundColor: "white",
  borderRadius: 32,
  boxShadow: "0 10px 30px rgba(15,23,42,0.08)",
};

const Title: React.FC<{ a: string; b: string; color: string }> = ({
  a,
  b,
  color,
}) => {
  const frame = useCurrentFrame();
  const inA = pop(frame, 2, 18);
  const inB = pop(frame, 8, 18);
  const out = ramp(frame, FEATURE_LEN - 8, FEATURE_LEN);
  return (
    <div
      style={{
        position: "absolute",
        top: 250,
        left: 80,
        fontFamily: display,
        fontWeight: 800,
        fontSize: 136,
        lineHeight: 1.02,
        letterSpacing: -5,
        color: C.ink,
        opacity: 1 - out,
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
  );
};

const Screen: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const frame = useCurrentFrame();
  const enter = ramp(frame, 0, 12);
  const out = ramp(frame, FEATURE_LEN - 8, FEATURE_LEN);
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

const DAYS = ["L", "M", "M", "J", "V", "S", "D"];

const Calendar: React.FC = () => {
  const frame = useCurrentFrame();
  const chip = pop(frame, 44, 12);
  return (
    <Screen>
      <div style={{ fontSize: 46, fontWeight: 700 }}>Noviembre 2026</div>
      <div
        style={{
          display: "flex",
          gap: 36,
          marginTop: 18,
          fontSize: 30,
          fontWeight: 600,
          color: C.slate,
        }}
      >
        {[
          ["Con mamá", C.coral],
          ["Con papá", C.blue],
        ].map(([label, color]) => (
          <div
            key={label}
            style={{ display: "flex", alignItems: "center", gap: 12 }}
          >
            <div
              style={{
                width: 26,
                height: 26,
                borderRadius: 13,
                backgroundColor: color,
              }}
            />
            {label}
          </div>
        ))}
      </div>
      <div
        style={{
          display: "grid",
          gridTemplateColumns: "repeat(7, 1fr)",
          gap: 10,
          marginTop: 34,
        }}
      >
        {DAYS.map((d, i) => (
          <div
            key={i}
            style={{
              textAlign: "center",
              fontSize: 26,
              fontWeight: 600,
              color: C.mist,
            }}
          >
            {d}
          </div>
        ))}
        {Array.from({ length: 6 }, (_, i) => (
          <div key={`pad${i}`} />
        ))}
        {Array.from({ length: 30 }, (_, i) => {
          const day = i + 1;
          const week = Math.floor((day + 5) / 7);
          const color = week % 2 === 0 ? C.coral : C.blue;
          const fill = pop(frame, 10 + i * 0.9, 16);
          const handoff = day === 13;
          return (
            <div
              key={day}
              style={{
                height: 84,
                borderRadius: 22,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                fontSize: 32,
                fontWeight: 700,
                color: fill > 0.5 ? "white" : C.slate,
                backgroundColor: fill > 0.02 ? color : "#EEF2F7",
                opacity: 0.35 + fill * 0.65,
                scale: 0.8 + fill * 0.2 + (handoff ? chip * 0.14 : 0),
                outline: handoff ? `${chip * 7}px solid ${C.ink}` : undefined,
              }}
            >
              {day}
            </div>
          );
        })}
      </div>
      <div
        style={{
          ...card,
          marginTop: 30,
          padding: "28px 32px",
          display: "flex",
          alignItems: "center",
          gap: 24,
          scale: chip,
          transformOrigin: "50% 0%",
        }}
      >
        <div
          style={{
            width: 14,
            height: 84,
            borderRadius: 7,
            background: `linear-gradient(${C.blue}, ${C.coral})`,
          }}
        />
        <div>
          <div style={{ fontSize: 36, fontWeight: 700 }}>
            Entrega en la escuela
          </div>
          <div style={{ fontSize: 30, color: C.slate, marginTop: 6 }}>
            Viernes 13 · 6:00 pm
          </div>
        </div>
      </div>
    </Screen>
  );
};

const EXPENSES = [
  ["Uniforme escolar", 850, C.blue],
  ["Consulta pediatra", 600, C.coral],
  ["Útiles", 430, C.green],
] as const;

const Expenses: React.FC = () => {
  const frame = useCurrentFrame();
  const balance = pop(frame, 34, 16);
  const amount = Math.round(
    interpolate(frame, [36, 58], [0, 940], {
      extrapolateLeft: "clamp",
      extrapolateRight: "clamp",
    }),
  );
  return (
    <Screen>
      <div style={{ fontSize: 46, fontWeight: 700 }}>Gastos del mes</div>
      <div
        style={{
          display: "flex",
          flexDirection: "column",
          gap: 18,
          marginTop: 30,
        }}
      >
        {EXPENSES.map(([name, price, color], i) => {
          const p = pop(frame, 8 + i * 7, 15);
          return (
            <div
              key={name}
              style={{
                ...card,
                padding: "26px 30px",
                display: "flex",
                alignItems: "center",
                gap: 24,
                opacity: p,
                translate: `${(1 - p) * 120}px 0px`,
              }}
            >
              <div
                style={{
                  width: 76,
                  height: 76,
                  borderRadius: 24,
                  backgroundColor: color,
                  opacity: 0.9,
                }}
              />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 36, fontWeight: 700 }}>{name}</div>
                <div style={{ fontSize: 28, color: C.green, fontWeight: 600 }}>
                  Con comprobante
                </div>
              </div>
              <div style={{ fontSize: 40, fontWeight: 700 }}>${price}</div>
            </div>
          );
        })}
      </div>
      <div
        style={{
          marginTop: 26,
          padding: "34px 36px 40px",
          borderRadius: 36,
          color: "white",
          background: `linear-gradient(135deg, ${C.ink}, ${C.blueDeep})`,
          scale: balance,
          transformOrigin: "50% 0%",
        }}
      >
        <div style={{ fontSize: 30, fontWeight: 600, opacity: 0.75 }}>
          A cada quien le toca
        </div>
        <div
          style={{
            fontFamily: display,
            fontSize: 124,
            fontWeight: 800,
            letterSpacing: -4,
            lineHeight: 1.1,
          }}
        >
          ${amount}
        </div>
        <div
          style={{
            display: "flex",
            height: 22,
            borderRadius: 11,
            overflow: "hidden",
            marginTop: 14,
            backgroundColor: "rgba(255,255,255,0.18)",
          }}
        >
          <div
            style={{
              width: `${ramp(frame, 38, 60) * 50}%`,
              backgroundColor: C.coral,
            }}
          />
          <div
            style={{
              width: `${ramp(frame, 38, 60) * 50}%`,
              backgroundColor: C.blue,
            }}
          />
        </div>
      </div>
    </Screen>
  );
};

const Messages: React.FC = () => {
  const frame = useCurrentFrame();
  const draft = pop(frame, 6, 15);
  const strike = ramp(frame, 22, 32);
  const better = pop(frame, 32, 13);
  return (
    <Screen>
      <div style={{ fontSize: 30, fontWeight: 600, color: C.slate }}>
        Tu borrador
      </div>
      <div
        style={{
          position: "relative",
          marginTop: 14,
          padding: "30px 34px",
          borderRadius: 34,
          backgroundColor: "#FEECEC",
          border: `4px solid ${C.red}`,
          fontSize: 42,
          fontWeight: 600,
          lineHeight: 1.25,
          scale: draft,
          transformOrigin: "0% 0%",
          opacity: 1 - strike * 0.55,
        }}
      >
        Otra vez llegas tarde. Siempre es lo mismo contigo.
        <div
          style={{
            position: "absolute",
            left: 24,
            right: 24,
            top: "50%",
            height: 8,
            borderRadius: 4,
            backgroundColor: C.red,
            scale: `${strike} 1`,
            transformOrigin: "0% 50%",
          }}
        />
      </div>
      <div
        style={{
          marginTop: 40,
          fontSize: 30,
          fontWeight: 700,
          color: C.green,
          opacity: better,
        }}
      >
        Sugerencia en tono neutral
      </div>
      <div
        style={{
          ...card,
          marginTop: 14,
          padding: "32px 34px",
          border: `4px solid ${C.green}`,
          fontSize: 44,
          fontWeight: 600,
          lineHeight: 1.25,
          scale: better,
          transformOrigin: "50% 0%",
        }}
      >
        ¿Podemos confirmar la hora de entrega del viernes?
        <div
          style={{
            marginTop: 26,
            padding: "22px 0",
            borderRadius: 24,
            textAlign: "center",
            color: "white",
            fontSize: 34,
            fontWeight: 700,
            backgroundColor: C.green,
          }}
        >
          Usar este mensaje
        </div>
      </div>
      <div
        style={{
          marginTop: 26,
          fontSize: 26,
          lineHeight: 1.3,
          color: C.slate,
          opacity: better,
        }}
      >
        Ayuda a redactar. No sustituye asesoría profesional.
      </div>
    </Screen>
  );
};

const FEATURES = [
  { a: "Fechas", b: "claras.", color: C.blue, Body: Calendar },
  { a: "Cuentas", b: "claras.", color: C.green, Body: Expenses },
  { a: "Mensajes", b: "claros.", color: C.coral, Body: Messages },
];

export const Features: React.FC = () => {
  const frame = useCurrentFrame();
  const rise = pop(frame, 0, 20);
  return (
    <AbsoluteFill
      style={{
        background: `linear-gradient(170deg, ${C.paper} 0%, #DCE8FF 100%)`,
      }}
    >
      {FEATURES.map(({ a, b, color }, i) => (
        <Sequence
          key={a}
          from={i * FEATURE_LEN}
          durationInFrames={FEATURE_LEN}
          layout="none"
        >
          <Title a={a} b={b} color={color} />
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
          {FEATURES.map(({ a, Body }, i) => (
            <Sequence
              key={a}
              from={i * FEATURE_LEN}
              durationInFrames={FEATURE_LEN}
            >
              <Body />
            </Sequence>
          ))}
        </div>
      </div>
    </AbsoluteFill>
  );
};
