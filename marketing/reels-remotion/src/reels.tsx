import { interpolate, useCurrentFrame } from "remotion";
import { Caret, Tap, typed } from "./demo/Phone";
import { makeReel, shot } from "./kit";
import { C, display, pop, ramp } from "./theme";

// Reels 3-6: pantallas recreadas con datos de demostración.

const card: React.CSSProperties = {
  backgroundColor: "white",
  borderRadius: 32,
  boxShadow: "0 10px 30px rgba(15,23,42,0.08)",
};

const H: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <div style={{ fontSize: 50, fontWeight: 700, marginBottom: 32 }}>
    {children}
  </div>
);

type RowT = {
  title: string;
  sub?: string;
  subColor?: string;
  right?: string;
  color: string;
  chip?: [text: string, bg: string, fg: string];
};

const Rows: React.FC<{ rows: RowT[]; from?: number }> = ({
  rows,
  from = 8,
}) => {
  const frame = useCurrentFrame();
  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 22 }}>
      {rows.map(({ title, sub, subColor, right, color, chip }, i) => {
        const p = pop(frame, from + i * 7, 15);
        return (
          <div
            key={title}
            style={{
              ...card,
              padding: "36px 32px",
              display: "flex",
              alignItems: "center",
              gap: 24,
              opacity: p,
              translate: `${(1 - p) * 120}px 0px`,
            }}
          >
            <div
              style={{
                width: 88,
                height: 88,
                borderRadius: 28,
                backgroundColor: color,
                opacity: 0.9,
                flexShrink: 0,
              }}
            />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 40, fontWeight: 700 }}>{title}</div>
              {sub && (
                <div
                  style={{
                    fontSize: 30,
                    fontWeight: 600,
                    color: subColor ?? C.slate,
                  }}
                >
                  {sub}
                </div>
              )}
            </div>
            {right && (
              <div style={{ fontSize: 44, fontWeight: 700 }}>{right}</div>
            )}
            {chip && (
              <div
                style={{
                  padding: "10px 22px",
                  borderRadius: 22,
                  fontSize: 28,
                  fontWeight: 700,
                  backgroundColor: chip[1],
                  color: chip[2],
                }}
              >
                {chip[0]}
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
};

const Field: React.FC<{
  label: string;
  at: number;
  big?: boolean;
  children: React.ReactNode;
}> = ({ label, at, big, children }) => {
  const frame = useCurrentFrame();
  const p = pop(frame, at, 16);
  return (
    <div
      style={{
        ...card,
        padding: "28px 32px 32px",
        marginBottom: 22,
        opacity: p,
        translate: `0px ${(1 - p) * 40}px`,
      }}
    >
      <div style={{ fontSize: 30, fontWeight: 600, color: C.slate }}>
        {label}
      </div>
      <div
        style={{
          minHeight: big ? 98 : 60,
          fontSize: big ? 80 : 46,
          fontWeight: 700,
          fontFamily: big ? display : undefined,
          letterSpacing: big ? -2 : 0,
        }}
      >
        {children}
      </div>
    </div>
  );
};

const Button: React.FC<{
  label: string;
  color: string;
  at: number;
  press?: number;
}> = ({ label, color, at, press }) => {
  const frame = useCurrentFrame();
  const p = pop(frame, at, 14);
  const dip =
    press === undefined
      ? 0
      : ramp(frame, press - 2, press + 3) - ramp(frame, press + 3, press + 10);
  return (
    <div
      style={{
        position: "relative",
        marginTop: 28,
        padding: "38px 0",
        borderRadius: 34,
        textAlign: "center",
        color: "white",
        fontSize: 40,
        fontWeight: 700,
        backgroundColor: color,
        boxShadow: `0 16px 36px ${color}55`,
        opacity: Math.min(1, p * 1.4),
        scale: (0.85 + p * 0.15) * (1 - dip * 0.06),
      }}
    >
      {label}
      {press !== undefined && <Tap x={350} y={62} at={press} />}
    </div>
  );
};

const Pill: React.FC<{
  at: number;
  bg?: string;
  fg?: string;
  children: React.ReactNode;
}> = ({ at, bg = "#DCFCE7", fg = "#047857", children }) => {
  const frame = useCurrentFrame();
  return (
    <div
      style={{
        display: "inline-block",
        padding: "18px 34px",
        borderRadius: 34,
        backgroundColor: bg,
        color: fg,
        fontSize: 36,
        fontWeight: 700,
        scale: pop(frame, at, 13),
        transformOrigin: "0% 50%",
      }}
    >
      {children}
    </div>
  );
};

const Note: React.FC<{ at: number; children: React.ReactNode }> = ({
  at,
  children,
}) => {
  const frame = useCurrentFrame();
  return (
    <div
      style={{
        marginTop: 24,
        fontSize: 26,
        lineHeight: 1.3,
        color: C.slate,
        opacity: ramp(frame, at, at + 10),
      }}
    >
      {children}
    </div>
  );
};

// ---------- Reel 3: gastos con comprobante ----------

const CATEGORIES = ["Salud", "Escuela", "Ropa"];

const GastoForm: React.FC = () => {
  const frame = useCurrentFrame();
  const picked = pop(frame, 35, 14);
  return (
    <>
      <H>Nuevo gasto</H>
      <Field label="Concepto" at={4}>
        {typed(frame, "Consulta pediatra", 8, 22)}
        {frame < 24 && <Caret color={C.blueDeep} />}
      </Field>
      <Field label="Monto" at={8} big>
        {typed(frame, "$600.00", 24, 32)}
        {frame >= 24 && frame < 35 && <Caret color={C.blueDeep} />}
      </Field>
      <div style={{ display: "flex", gap: 14, margin: "10px 0" }}>
        {CATEGORIES.map((name, i) => (
          <div
            key={name}
            style={{
              padding: "20px 36px",
              borderRadius: 34,
              fontSize: 36,
              fontWeight: 700,
              backgroundColor: i === 0 && picked > 0.5 ? C.blue : "white",
              color: i === 0 && picked > 0.5 ? "white" : C.slate,
              scale: i === 0 ? 1 + Math.sin(picked * Math.PI) * 0.12 : 1,
            }}
          >
            {name}
          </div>
        ))}
      </div>
      <Button label="Guardar gasto" color={C.blue} at={6} press={46} />
    </>
  );
};

const GastoRecibo: React.FC = () => {
  const frame = useCurrentFrame();
  const drop = pop(frame, 4, 17);
  const scan = ramp(frame, 20, 40);
  return (
    <>
      <H>Adjuntar comprobante</H>
      <div
        style={{
          position: "relative",
          width: 560,
          margin: "20px auto 0",
          zoom: 1.15,
          padding: "36px 40px 40px",
          backgroundColor: "white",
          borderRadius: 12,
          boxShadow: "0 24px 60px rgba(15,23,42,0.18)",
          overflow: "hidden",
          translate: `0px ${(1 - drop) * 900}px`,
          rotate: `${-3 - (1 - drop) * 14}deg`,
        }}
      >
        <div style={{ fontSize: 30, fontWeight: 700, textAlign: "center" }}>
          CONSULTORIO PEDIÁTRICO
        </div>
        <div
          style={{
            fontSize: 26,
            color: C.slate,
            textAlign: "center",
            paddingBottom: 22,
            borderBottom: `4px dashed ${C.mist}`,
          }}
        >
          10 nov 2026 · Folio 0412
        </div>
        {[
          ["Consulta general", "$600.00"],
          ["IVA", "$0.00"],
        ].map(([k, v]) => (
          <div
            key={k}
            style={{
              display: "flex",
              justifyContent: "space-between",
              fontSize: 30,
              fontWeight: 500,
              marginTop: 20,
            }}
          >
            <span>{k}</span>
            <span>{v}</span>
          </div>
        ))}
        <div
          style={{
            display: "flex",
            justifyContent: "space-between",
            fontSize: 46,
            fontWeight: 700,
            marginTop: 24,
            paddingTop: 22,
            borderTop: `4px dashed ${C.mist}`,
          }}
        >
          <span>TOTAL</span>
          <span>$600.00</span>
        </div>
        <div
          style={{
            position: "absolute",
            left: 0,
            right: 0,
            top: `${scan * 100}%`,
            height: 10,
            backgroundColor: C.blue,
            boxShadow: `0 0 40px 14px ${C.blue}`,
            opacity: frame >= 20 && frame < 40 ? 0.85 : 0,
          }}
        />
      </div>
      <div style={{ marginTop: 44, textAlign: "center" }}>
        <Pill at={42}>✓ Comprobante adjunto</Pill>
      </div>
    </>
  );
};

const EXPENSES: RowT[] = [
  { title: "Uniforme escolar", right: "$850", color: C.blue },
  { title: "Consulta pediatra", right: "$600", color: C.coral },
  { title: "Útiles", right: "$430", color: C.green },
].map((r) => ({ ...r, sub: "Con comprobante", subColor: C.green }));

const GastoBalance: React.FC = () => {
  const frame = useCurrentFrame();
  const balance = pop(frame, 30, 16);
  const amount = Math.round(
    interpolate(frame, [32, 52], [0, 940], {
      extrapolateLeft: "clamp",
      extrapolateRight: "clamp",
    }),
  );
  const half = ramp(frame, 34, 54) * 50;
  return (
    <>
      <H>Gastos del mes</H>
      <Rows rows={EXPENSES} from={4} />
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
          <div style={{ width: `${half}%`, backgroundColor: C.coral }} />
          <div style={{ width: `${half}%`, backgroundColor: C.blue }} />
        </div>
      </div>
    </>
  );
};

// ---------- Reel 4: salud ----------

const AMBER = "#F59E0B";

const SaludAlergias: React.FC = () => (
  <>
    <H>Alergias</H>
    <Rows
      rows={[
        {
          title: "Penicilina",
          sub: "Evitar antibióticos",
          color: C.red,
          chip: ["Grave", "#FEE2E2", "#B91C1C"],
        },
        {
          title: "Cacahuate",
          sub: "Avisar en la escuela",
          color: AMBER,
          chip: ["Moderada", "#FEF3C7", "#B45309"],
        },
        {
          title: "Polen",
          sub: "En primavera",
          color: C.green,
          chip: ["Leve", "#DCFCE7", "#047857"],
        },
      ]}
    />
    <Note at={30}>Datos de ejemplo. No sustituye atención médica.</Note>
  </>
);

const SaludVacunas: React.FC = () => {
  const frame = useCurrentFrame();
  const next = pop(frame, 30, 14);
  return (
    <>
      <H>Vacunas</H>
      <Rows
        rows={[
          {
            title: "Influenza",
            sub: "Aplicada 12/10/2026",
            right: "✓",
            color: C.blue,
          },
          {
            title: "Triple viral",
            sub: "Aplicada 03/02/2026",
            right: "✓",
            color: C.coral,
          },
        ]}
      />
      <div
        style={{
          marginTop: 26,
          padding: "32px 36px 36px",
          borderRadius: 36,
          color: "white",
          background: `linear-gradient(135deg, ${C.ink}, ${C.blueDeep})`,
          scale: next,
          transformOrigin: "50% 0%",
        }}
      >
        <div style={{ fontSize: 30, fontWeight: 600, opacity: 0.75 }}>
          Próxima dosis
        </div>
        <div
          style={{
            fontFamily: display,
            fontSize: 84,
            fontWeight: 800,
            letterSpacing: -3,
            lineHeight: 1.15,
          }}
        >
          12 oct 2027
        </div>
        <div style={{ fontSize: 34, fontWeight: 600 }}>Influenza</div>
      </div>
    </>
  );
};

const SaludRegistros: React.FC = () => (
  <>
    <H>Registros médicos</H>
    <Rows
      rows={[
        {
          title: "Antihistamínico",
          sub: "Receta",
          color: C.blue,
          chip: ["PDF", "#DBEAFE", C.blueDeep],
        },
        {
          title: "Rinitis alérgica",
          sub: "Diagnóstico",
          color: C.red,
          chip: ["Foto", "#DBEAFE", C.blueDeep],
        },
        {
          title: "Revisión anual",
          sub: "Cita · 14 ene 2027",
          color: "#8B5CF6",
        },
      ]}
    />
    <Button label="Compartir ficha de emergencia" color={C.coral} at={36} />
  </>
);

// ---------- Reel 5: invitar al otro adulto ----------

const InvitaFamilia: React.FC = () => {
  const frame = useCurrentFrame();
  return (
    <>
      <H>Crear familia</H>
      <Field label="Nombre de la familia" at={4}>
        {typed(frame, "Familia de Sofi y Leo", 8, 26)}
        {frame < 30 && <Caret color={C.blueDeep} />}
      </Field>
      <div style={{ display: "flex", gap: 14, margin: "10px 0" }}>
        <Pill at={28} bg="#FFE4E6" fg="#BE123C">
          Sofi · 7 años
        </Pill>
        <Pill at={33} bg="#DBEAFE" fg={C.blueDeep}>
          Leo · 4 años
        </Pill>
      </div>
      <Button label="Crear familia" color={C.blue} at={6} press={44} />
    </>
  );
};

const CODE = "K7M2P9QX";

const InvitaCodigo: React.FC = () => {
  const frame = useCurrentFrame();
  return (
    <>
      <H>Invitar al otro adulto</H>
      <div
        style={{
          padding: "34px 30px 40px",
          borderRadius: 36,
          color: "white",
          background: `linear-gradient(135deg, ${C.ink}, ${C.blueDeep})`,
        }}
      >
        <div
          style={{
            fontSize: 28,
            fontWeight: 700,
            letterSpacing: 3,
            opacity: 0.75,
            textAlign: "center",
          }}
        >
          CÓDIGO DE INVITACIÓN
        </div>
        <div
          style={{
            display: "flex",
            justifyContent: "center",
            gap: 10,
            marginTop: 24,
          }}
        >
          {CODE.split("").map((ch, i) => {
            const p = pop(frame, 8 + i * 3, 11);
            return (
              <div
                key={i}
                style={{
                  width: 68,
                  height: 96,
                  borderRadius: 18,
                  backgroundColor: "rgba(255,255,255,0.14)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  fontFamily: display,
                  fontSize: 56,
                  fontWeight: 800,
                  scale: p,
                }}
              >
                {ch}
              </div>
            );
          })}
        </div>
      </div>
      <Button label="Invitar por WhatsApp" color="#16A34A" at={32} press={46} />
      <Note at={40}>Código de ejemplo. Lo genera la app para tu familia.</Note>
    </>
  );
};

const SHARED: RowT[] = ["Calendario", "Gastos", "Salud", "Escuela"].map(
  (title, i) => ({
    title,
    right: "✓",
    color: [C.coral, C.green, C.red, C.blue][i],
  }),
);

const InvitaJuntos: React.FC = () => {
  const frame = useCurrentFrame();
  const join = pop(frame, 4, 16);
  const link = ramp(frame, 14, 24);
  return (
    <>
      <div
        style={{
          position: "relative",
          height: 250,
          display: "flex",
          justifyContent: "center",
          alignItems: "center",
          gap: 150,
        }}
      >
        <div
          style={{
            position: "absolute",
            width: 190,
            height: 14,
            borderRadius: 7,
            background: `linear-gradient(90deg, ${C.coral}, ${C.blue})`,
            scale: `${link} 1`,
          }}
        />
        {[
          ["Tú", C.coral, -1],
          ["Invitado", C.blue, 1],
        ].map(([label, color, side]) => (
          <div
            key={label}
            style={{
              width: 190,
              height: 190,
              borderRadius: 95,
              backgroundColor: color as string,
              color: "white",
              fontSize: 36,
              fontWeight: 700,
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              boxShadow: "0 20px 44px rgba(15,23,42,0.2)",
              opacity: join,
              translate: `${(1 - join) * 220 * (side as number)}px 0px`,
            }}
          >
            {label}
          </div>
        ))}
      </div>
      <div style={{ textAlign: "center", marginBottom: 26 }}>
        <Pill at={22}>✓ Invitación aceptada</Pill>
      </div>
      <Rows rows={SHARED} from={28} />
    </>
  );
};

// ---------- Reel 6: tres hábitos ----------

const HabEscrito: React.FC = () => (
  <>
    <H>Actividad</H>
    <Rows
      rows={[
        {
          title: "Entrega viernes 6:00 pm",
          sub: "Confirmada por ambos",
          subColor: C.green,
          color: C.blue,
        },
        {
          title: "Cambio de fin de semana",
          sub: "Aceptado · 8 nov",
          subColor: C.green,
          color: C.coral,
        },
        {
          title: "Cita con el dentista",
          sub: "Registrada · 5 nov",
          color: C.green,
        },
      ]}
    />
    <div style={{ marginTop: 28 }}>
      <Pill at={34}>✓ Todo queda registrado</Pill>
    </div>
  </>
);

const DAYS = ["L", "M", "M", "J", "V", "S", "D"];

const HabCalendario: React.FC = () => {
  const frame = useCurrentFrame();
  const chip = pop(frame, 40, 12);
  return (
    <>
      <div style={{ fontSize: 46, fontWeight: 700 }}>Noviembre 2026</div>
      <div
        style={{
          display: "grid",
          gridTemplateColumns: "repeat(7, 1fr)",
          gap: 10,
          marginTop: 26,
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
          const fill = pop(frame, 8 + i * 0.9, 16);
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
                backgroundColor:
                  fill > 0.02 ? (week % 2 === 0 ? C.coral : C.blue) : "#EEF2F7",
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
          scale: chip,
          transformOrigin: "50% 0%",
        }}
      >
        <div style={{ fontSize: 36, fontWeight: 700 }}>
          Entrega en la escuela
        </div>
        <div style={{ fontSize: 30, color: C.slate, marginTop: 6 }}>
          Viernes 13 · 6:00 pm
        </div>
      </div>
    </>
  );
};

const HabGastos: React.FC = () => (
  <>
    <H>Gastos del mes</H>
    <Rows rows={EXPENSES} />
    <div style={{ marginTop: 28 }}>
      <Pill at={34}>✓ 3 de 3 con comprobante</Pill>
    </div>
  </>
);

// ---------- Definiciones ----------

export const ReelGastos = makeReel({
  hook: {
    lines: ["¿Quién", "pagó", "qué?"],
    bubbles: [
      "¿Pagaste el uniforme?",
      "Yo pagué el doctor",
      "¿Cuánto fue?",
      "Te mandé el recibo",
      "¿Cuál recibo?",
      "Foto_2041.jpg",
      "Eso ya lo pagué yo",
      "No me cuadra",
    ],
    vo: "r3_h",
  },
  steps: [
    {
      a: "Registra",
      b: "el gasto.",
      color: C.blue,
      Body: shot("expense-form.png", 32, 42),
      vo: "r3_1",
    },
    {
      a: "Adjunta",
      b: "el recibo.",
      color: C.coral,
      Body: shot("expense-form.png", 58, 72),
      vo: "r3_2",
    },
    {
      a: "Mismo",
      b: "balance.",
      color: C.green,
      Body: shot("expenses.png", 32, 38),
      vo: "r3_3",
    },
  ],
  cta: "r3_cta",
});

export const ReelSalud = makeReel({
  hook: {
    lines: ["¿Alergias?", "¿Vacunas?", "¿Recetas?"],
    bubbles: [
      "¿Ya le tocaba la vacuna?",
      "No me acuerdo",
      "¿Qué le recetaron?",
      "Búscalo más arriba",
      "¿Era alérgico a algo?",
      "Creo que sí",
      "¿Dónde está la cartilla?",
      "En la otra casa",
    ],
    vo: "r4_h",
  },
  steps: [
    {
      a: "Alergias",
      b: "a la mano.",
      color: C.coral,
      Body: shot("health-allergies.png", 32, 44),
      vo: "r4_1",
    },
    {
      a: "Vacunas",
      b: "al día.",
      color: C.blue,
      Body: shot("health-vaccines.png", 32, 44),
      vo: "r4_2",
    },
    {
      a: "Crecimiento",
      b: "con curvas OMS.",
      color: C.green,
      Body: shot("health-growth.png", 44, 66),
      vo: "r4_3",
    },
  ],
  cta: "r4_cta",
});

export const ReelInvita = makeReel({
  hook: {
    lines: ["¿Todo lo", "organizas", "tú?"],
    bubbles: [
      "¿A qué hora lo recoges?",
      "¿Qué día te toca?",
      "Te lo dije ayer",
      "No vi el mensaje",
      "¿Cuánto te debo?",
      "Luego te digo",
      "¿Y la junta escolar?",
      "No sabía",
    ],
    vo: "r5_h",
  },
  steps: [
    {
      a: "Crea tu",
      b: "familia.",
      color: C.blue,
      Body: shot("settings.png", 34, 46),
      vo: "r5_1",
    },
    {
      a: "Comparte",
      b: "el código.",
      color: C.green,
      Body: shot("invite-code.png", 36, 48),
      vo: "r5_2",
    },
    {
      a: "Coordinen",
      b: "juntos.",
      color: C.coral,
      Body: shot("calendar.png", 32, 44),
      vo: "r5_3",
    },
  ],
  cta: "r5_cta",
});

export const ReelHabitos = makeReel({
  hook: {
    lines: ["3 hábitos", "para", "coordinar", "mejor."],
    bubbles: [
      "Quedamos el viernes",
      "Yo entendí sábado",
      "¿Cuándo dijimos eso?",
      "Hace como 300 mensajes",
      "¿Pagaste el uniforme?",
      "Eso ya lo hablamos",
      "No lo encuentro",
      "...",
    ],
    vo: "r6_h",
  },
  steps: [
    {
      a: "1. Todo",
      b: "por escrito.",
      color: C.blue,
      Body: shot("home.png", 48, 64),
      vo: "r6_1",
    },
    {
      a: "2. Fechas",
      b: "en agenda.",
      color: C.coral,
      Body: shot("calendar.png", 30, 42),
      vo: "r6_2",
    },
    {
      a: "3. Gastos",
      b: "con recibo.",
      color: C.green,
      Body: shot("expense-form.png", 56, 70),
      vo: "r6_3",
    },
  ],
  cta: "r6_cta",
});
