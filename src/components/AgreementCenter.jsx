import { AlertCircle, CheckCircle, FileText, MessageSquare, Sparkles, XCircle } from 'lucide-react';
import {
  AGREEMENT_STATUS,
  getAgreementStatusClasses,
  getAgreementStatusLabel,
  getAgreementTypeLabel
} from '../domain/agreements';

const neutralTemplates = [
  'Puedo confirmar este cambio si queda registrado en el calendario.',
  'Necesito revisar la fecha propuesta y responder antes del vencimiento.',
  'Propongo una alternativa que mantenga la rutina de Sofia.'
];

const AgreementCenter = ({ agreements, hasAiAccess, onRespond }) => {
  return (
    <section className="space-y-5">
      <div className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
        <div className="flex flex-col gap-3 md:flex-row md:items-start md:justify-between">
          <div>
            <p className="text-sm font-semibold text-blue-700">Centro de Acuerdos</p>
            <h3 className="text-xl font-bold text-slate-950">Solicitudes estructuradas, sin chat libre</h3>
            <p className="mt-2 max-w-2xl text-sm text-slate-600">
              Cada solicitud tiene estado, vencimiento y auditoria. La IA, cuando existe, solo ayuda a redactar; no
              decide ni modifica eventos o gastos sin confirmacion humana.
            </p>
          </div>
          <div
            className={`rounded-lg border px-3 py-2 text-sm font-semibold ${
              hasAiAccess ? 'border-cyan-200 bg-cyan-50 text-cyan-800' : 'border-slate-200 bg-slate-50 text-slate-600'
            }`}
          >
            {hasAiAccess ? 'IA disponible para redaccion neutral' : 'IA bloqueada en Familiar Esencial'}
          </div>
        </div>
      </div>

      <div className="grid gap-4 xl:grid-cols-[minmax(0,1fr)_360px]">
        <div className="space-y-3">
          {agreements.map((agreement) => (
            <article key={agreement.id} className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
              <div className="mb-3 flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                <div>
                  <div className="mb-2 flex flex-wrap items-center gap-2">
                    <span className="rounded-full bg-slate-100 px-3 py-1 text-xs font-bold text-slate-700">
                      {getAgreementTypeLabel(agreement.type)}
                    </span>
                    <span className={`rounded-full border px-3 py-1 text-xs font-bold ${getAgreementStatusClasses(agreement.status)}`}>
                      {getAgreementStatusLabel(agreement.status)}
                    </span>
                  </div>
                  <h4 className="font-bold text-slate-950">{agreement.title}</h4>
                  <p className="mt-1 text-sm text-slate-600">{agreement.summary}</p>
                </div>
                <p className="text-sm text-slate-500">Vence {agreement.dueDate}</p>
              </div>

              <div className="mb-4 rounded-lg bg-slate-50 p-3 text-sm text-slate-600">
                <p>
                  De <span className="font-semibold text-slate-900">{agreement.requestedBy}</span> para{' '}
                  <span className="font-semibold text-slate-900">{agreement.requestedTo}</span>
                </p>
                <ul className="mt-2 list-inside list-disc text-xs">
                  {agreement.auditTrail.map((entry) => (
                    <li key={entry}>{entry}</li>
                  ))}
                </ul>
              </div>

              <div className="flex flex-wrap gap-2">
                <button
                  type="button"
                  onClick={() => onRespond(agreement.id, AGREEMENT_STATUS.ACCEPTED)}
                  className="inline-flex items-center gap-2 rounded-lg bg-emerald-600 px-3 py-2 text-sm font-bold text-white hover:bg-emerald-700"
                >
                  <CheckCircle className="h-4 w-4" />
                  Aceptar
                </button>
                <button
                  type="button"
                  onClick={() => onRespond(agreement.id, AGREEMENT_STATUS.COUNTERED)}
                  className="inline-flex items-center gap-2 rounded-lg border border-blue-200 px-3 py-2 text-sm font-bold text-blue-700 hover:bg-blue-50"
                >
                  <MessageSquare className="h-4 w-4" />
                  Contrapropuesta
                </button>
                <button
                  type="button"
                  onClick={() => onRespond(agreement.id, AGREEMENT_STATUS.DECLINED)}
                  className="inline-flex items-center gap-2 rounded-lg border border-rose-200 px-3 py-2 text-sm font-bold text-rose-700 hover:bg-rose-50"
                >
                  <XCircle className="h-4 w-4" />
                  Rechazar
                </button>
              </div>
            </article>
          ))}
        </div>

        <aside className="space-y-4">
          <div className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
            <div className="mb-3 flex items-center gap-2">
              <FileText className="h-5 w-5 text-slate-600" />
              <h4 className="font-bold text-slate-950">Respuestas neutras</h4>
            </div>
            <div className="space-y-2">
              {neutralTemplates.map((template) => (
                <p key={template} className="rounded-lg bg-slate-50 p-3 text-sm text-slate-600">
                  {template}
                </p>
              ))}
            </div>
          </div>

          <div className={`rounded-xl border p-5 shadow-sm ${hasAiAccess ? 'border-cyan-200 bg-cyan-50' : 'border-slate-200 bg-slate-50'}`}>
            <div className="mb-3 flex items-center gap-2">
              {hasAiAccess ? <Sparkles className="h-5 w-5 text-cyan-700" /> : <AlertCircle className="h-5 w-5 text-slate-500" />}
              <h4 className={`font-bold ${hasAiAccess ? 'text-cyan-950' : 'text-slate-700'}`}>Asistencia IA</h4>
            </div>
            {hasAiAccess ? (
              <div className="space-y-3 text-sm text-cyan-950">
                <p>Puede resumir acuerdos pendientes y proponer redacciones neutrales.</p>
                <p className="rounded-lg bg-white/70 p-3">
                  Sugerencia: "Propongo confirmar el cambio solo si ambos estamos de acuerdo y queda registrado en el
                  calendario compartido."
                </p>
              </div>
            ) : (
              <p className="text-sm text-slate-600">
                Disponible en Familiar Plus IA. En Esencial no se muestra chat IA ni se consume API.
              </p>
            )}
          </div>
        </aside>
      </div>
    </section>
  );
};

export default AgreementCenter;
