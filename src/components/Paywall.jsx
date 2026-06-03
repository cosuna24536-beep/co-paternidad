import { CheckCircle, CreditCard, ShieldCheck, Sparkles } from 'lucide-react';
import { SUBSCRIPTION_PLANS } from '../domain/subscriptions';

const Paywall = ({ onStartTrial, onRestorePurchase }) => {
  return (
    <section className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
      <div className="mb-5 flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
        <div>
          <p className="text-sm font-semibold text-blue-700">Suscripcion familiar</p>
          <h2 className="mt-1 text-2xl font-bold text-slate-950">14 dias gratis para coordinar sin friccion</h2>
          <p className="mt-2 max-w-2xl text-sm text-slate-600">
            Una sola suscripcion desbloquea la familia completa. Mama, papa o tutor puede pagar y el co-padre
            entra sin comprar otro plan.
          </p>
        </div>
        <div className="flex items-center gap-2 rounded-lg border border-blue-100 bg-blue-50 px-3 py-2 text-sm font-semibold text-blue-800">
          <ShieldCheck className="h-4 w-4" />
          Controlado por entitlements
        </div>
      </div>

      <div className="grid gap-4 lg:grid-cols-2">
        {SUBSCRIPTION_PLANS.map((plan) => (
          <article
            key={plan.id}
            className={`flex flex-col rounded-xl border p-5 ${
              plan.includesAi ? 'border-slate-900 bg-slate-950 text-white' : 'border-slate-200 bg-slate-50 text-slate-950'
            }`}
          >
            <div className="mb-4 flex items-start justify-between gap-3">
              <div>
                <div className="flex items-center gap-2">
                  <h3 className="text-lg font-bold">{plan.displayName}</h3>
                  {plan.includesAi && <Sparkles className="h-4 w-4 text-cyan-300" />}
                </div>
                <p className={`mt-1 text-sm ${plan.includesAi ? 'text-slate-300' : 'text-slate-600'}`}>
                  {plan.description}
                </p>
              </div>
              <div className="text-right">
                <p className="text-xl font-bold">{plan.priceLabel}</p>
                <p className={`text-xs ${plan.includesAi ? 'text-slate-300' : 'text-slate-500'}`}>por familia</p>
              </div>
            </div>

            <ul className="mb-5 space-y-2 text-sm">
              {plan.features.map((feature) => (
                <li key={feature} className="flex gap-2">
                  <CheckCircle className={`mt-0.5 h-4 w-4 flex-none ${plan.includesAi ? 'text-cyan-300' : 'text-emerald-600'}`} />
                  <span>{feature}</span>
                </li>
              ))}
            </ul>

            <button
              type="button"
              onClick={() => onStartTrial(plan.id)}
              className={`mt-auto flex items-center justify-center gap-2 rounded-lg px-4 py-3 text-sm font-bold transition ${
                plan.includesAi
                  ? 'bg-white text-slate-950 hover:bg-cyan-50'
                  : 'bg-blue-600 text-white hover:bg-blue-700'
              }`}
            >
              <CreditCard className="h-4 w-4" />
              Iniciar prueba de {plan.trialDays} dias
            </button>
          </article>
        ))}
      </div>

      <div className="mt-5 flex flex-col gap-3 border-t border-slate-100 pt-4 text-sm text-slate-600 sm:flex-row sm:items-center sm:justify-between">
        <p>Al terminar la prueba se cobra automaticamente desde Apple o Google. Cancela cuando quieras en la store.</p>
        <button type="button" onClick={onRestorePurchase} className="font-semibold text-blue-700 hover:text-blue-900">
          Restaurar compra
        </button>
      </div>
    </section>
  );
};

export default Paywall;
