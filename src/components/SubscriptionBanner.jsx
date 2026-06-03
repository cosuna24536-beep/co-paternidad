import { CreditCard, Crown, LockKeyhole, Sparkles } from 'lucide-react';
import { ENTITLEMENTS, getSubscriptionPlan, getSubscriptionStatusLabel, hasEntitlement } from '../domain/subscriptions';

const SubscriptionBanner = ({ subscription, payer, onManage }) => {
  const plan = getSubscriptionPlan(subscription?.planId);
  const hasAiAccess = hasEntitlement(subscription, ENTITLEMENTS.AI_ACCESS);

  return (
    <section className="mb-6 rounded-xl border border-slate-200 bg-white p-4 shadow-sm">
      <div className="flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
        <div className="flex items-start gap-3">
          <div className="flex h-10 w-10 items-center justify-center rounded-lg bg-blue-50 text-blue-700">
            {hasAiAccess ? <Sparkles className="h-5 w-5" /> : <Crown className="h-5 w-5" />}
          </div>
          <div>
            <p className="text-sm font-bold text-slate-950">
              {plan.displayName} · {getSubscriptionStatusLabel(subscription?.status)}
            </p>
            <p className="text-sm text-slate-600">
              Paga {payer?.name ?? 'un adulto autorizado'} y desbloquea la familia completa. {subscription?.renewalLabel}
            </p>
          </div>
        </div>
        <div className="flex flex-wrap gap-2">
          <span className="inline-flex items-center gap-1 rounded-full bg-emerald-50 px-3 py-1 text-xs font-semibold text-emerald-800">
            <LockKeyhole className="h-3.5 w-3.5" />
            essential_access
          </span>
          <span
            className={`inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs font-semibold ${
              hasAiAccess ? 'bg-cyan-50 text-cyan-800' : 'bg-slate-100 text-slate-500'
            }`}
          >
            <Sparkles className="h-3.5 w-3.5" />
            ai_access {hasAiAccess ? 'activo' : 'bloqueado'}
          </span>
          <button
            type="button"
            onClick={onManage}
            className="inline-flex items-center gap-2 rounded-lg border border-slate-200 px-3 py-1 text-xs font-bold text-slate-700 hover:bg-slate-50"
          >
            <CreditCard className="h-3.5 w-3.5" />
            Gestionar
          </button>
        </div>
      </div>
    </section>
  );
};

export default SubscriptionBanner;
