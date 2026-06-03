import { CheckCircle, CreditCard, ShieldCheck, UserPlus } from 'lucide-react';
import {
  FAMILY_ROLES,
  SUBSCRIPTION_PLANS,
  SUBSCRIPTION_STATUS,
  getSubscriptionPlan,
  getSubscriptionStatusLabel
} from '../domain/subscriptions';

const roleLabels = {
  [FAMILY_ROLES.PAYER]: 'Payer',
  [FAMILY_ROLES.CO_PARENT]: 'Co-padre',
  [FAMILY_ROLES.GUARDIAN]: 'Tutor',
  [FAMILY_ROLES.VIEWER]: 'Viewer'
};

const SubscriptionPanel = ({ subscription, familyMembers, onStartTrial, onExpirePrototype }) => {
  const activePlan = getSubscriptionPlan(subscription?.planId);

  return (
    <section className="space-y-5">
      <div className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
        <div className="mb-4 flex flex-col gap-2 sm:flex-row sm:items-start sm:justify-between">
          <div>
            <p className="text-sm font-semibold text-blue-700">Configuracion de suscripcion</p>
            <h3 className="text-xl font-bold text-slate-950">Una compra, acceso familiar completo</h3>
          </div>
          <span className="rounded-full bg-blue-50 px-3 py-1 text-xs font-bold text-blue-800">
            {activePlan.displayName} · {getSubscriptionStatusLabel(subscription?.status)}
          </span>
        </div>

        <div className="grid gap-4 md:grid-cols-3">
          <div className="rounded-lg bg-slate-50 p-4">
            <p className="text-xs font-semibold uppercase tracking-wide text-slate-500">Producto Apple/Google</p>
            <p className="mt-1 font-mono text-sm text-slate-900">{activePlan.productIds.apple}</p>
          </div>
          <div className="rounded-lg bg-slate-50 p-4">
            <p className="text-xs font-semibold uppercase tracking-wide text-slate-500">Trial</p>
            <p className="mt-1 text-sm font-bold text-slate-900">{activePlan.trialDays} dias gratis</p>
          </div>
          <div className="rounded-lg bg-slate-50 p-4">
            <p className="text-xs font-semibold uppercase tracking-wide text-slate-500">Renovacion</p>
            <p className="mt-1 text-sm font-bold text-slate-900">{activePlan.priceLabel}</p>
          </div>
        </div>
      </div>

      <div className="grid gap-4 lg:grid-cols-2">
        {SUBSCRIPTION_PLANS.map((plan) => (
          <article key={plan.id} className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
            <div className="mb-3 flex items-start justify-between">
              <div>
                <h4 className="font-bold text-slate-950">{plan.displayName}</h4>
                <p className="text-sm text-slate-600">{plan.description}</p>
              </div>
              <p className="text-right text-lg font-bold text-slate-950">{plan.priceLabel}</p>
            </div>
            <ul className="mb-4 space-y-2 text-sm text-slate-700">
              {plan.features.map((feature) => (
                <li key={feature} className="flex gap-2">
                  <CheckCircle className="mt-0.5 h-4 w-4 flex-none text-emerald-600" />
                  <span>{feature}</span>
                </li>
              ))}
            </ul>
            <button
              type="button"
              onClick={() => onStartTrial(plan.id)}
              className="inline-flex w-full items-center justify-center gap-2 rounded-lg bg-blue-600 px-4 py-2 text-sm font-bold text-white hover:bg-blue-700"
            >
              <CreditCard className="h-4 w-4" />
              Simular cambio a {plan.shortName}
            </button>
          </article>
        ))}
      </div>

      <div className="rounded-xl border border-slate-200 bg-white p-5 shadow-sm">
        <div className="mb-4 flex items-center gap-2">
          <UserPlus className="h-5 w-5 text-slate-600" />
          <h4 className="font-bold text-slate-950">Adultos autorizados</h4>
        </div>
        <div className="grid gap-3 md:grid-cols-3">
          {familyMembers.map((member) => (
            <div key={member.id} className="rounded-lg border border-slate-200 p-4">
              <p className="font-bold text-slate-950">{member.name}</p>
              <p className="text-sm text-slate-600">{member.relationship}</p>
              <span className="mt-3 inline-block rounded-full bg-slate-100 px-3 py-1 text-xs font-bold text-slate-700">
                {roleLabels[member.role]}
              </span>
              <p className="mt-3 text-xs text-slate-500">{member.accessLabel}</p>
            </div>
          ))}
        </div>
      </div>

      <div className="rounded-xl border border-amber-200 bg-amber-50 p-4 text-sm text-amber-900">
        <div className="flex gap-2">
          <ShieldCheck className="mt-0.5 h-4 w-4 flex-none" />
          <p>
            Este panel simula RevenueCat/App Store/Google Play para validar UX y reglas de acceso. En produccion el
            backend debe verificar recibos y decidir los entitlements.
          </p>
        </div>
        <button
          type="button"
          onClick={() => onExpirePrototype(SUBSCRIPTION_STATUS.EXPIRED)}
          className="mt-3 text-xs font-bold text-amber-950 underline"
        >
          Simular suscripcion expirada
        </button>
      </div>
    </section>
  );
};

export default SubscriptionPanel;
