import {
  AlertTriangle,
  Copy,
  GraduationCap,
  HeartPulse,
  Phone,
  ShieldAlert,
  Stethoscope,
  UserRound,
  X,
} from 'lucide-react';
import { useState } from 'react';
import { CHILDREN, HEALTH_RECORDS } from '../data/mockData';
import type { ChildId } from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import { ChildAvatar } from './ChildAvatar';
import { DraggableBottomSheet } from './MotionPrimitives';

interface EmergencyKitSheetProps {
  open: boolean;
  onClose: () => void;
  onNotify: (msg: string) => void;
}

const EMERGENCY_CONTACTS = [
  {
    id: '911',
    label: 'Emergencias México (911)',
    detail: 'Ambulancia, policía y protección civil 24/7',
    phone: '911',
    dialHref: 'tel:911',
    urgent: true,
    Icon: ShieldAlert,
  },
  {
    id: 'pediatrician',
    label: 'Dra. Valeria Mendoza Ríos',
    detail: 'Pediatra · Consultorio Roma Sur',
    phone: '55 4120 8890',
    dialHref: 'tel:+525541208890',
    urgent: false,
    Icon: Stethoscope,
  },
  {
    id: 'papa',
    label: 'Carlos (Papá)',
    detail: 'Contacto directo de coparentalidad',
    phone: '55 3918 4412',
    dialHref: 'tel:+525539184412',
    urgent: false,
    Icon: UserRound,
  },
  {
    id: 'school',
    label: 'Primaria Benito Juárez',
    detail: 'Dirección y enfermería escolar · Puerta Norte',
    phone: '55 5612 3045',
    dialHref: 'tel:+525556123045',
    urgent: false,
    Icon: GraduationCap,
  },
];

const INSURANCE_INFO = {
  provider: 'GNP Gastos Médicos Mayores Familiar',
  policy: 'GMM-2026-884920-MX',
  emergencyPhone: '55 5227 9000',
  dialHref: 'tel:+525552279000',
  hospital: 'Hospital Ángeles Roma · Querétaro 58',
};

export function EmergencyKitSheet({
  open,
  onClose,
  onNotify,
}: EmergencyKitSheetProps) {
  const [selectedChild, setSelectedChild] = useState<ChildId>('sofia');
  const record = HEALTH_RECORDS[selectedChild];
  const childProfile = CHILDREN[selectedChild];

  const handleCopyPolicy = async () => {
    triggerAndroidHaptic('tap');
    const summary = `${INSURANCE_INFO.provider} · Póliza ${INSURANCE_INFO.policy} · ${childProfile.name} (${record.bloodType}) · Alergias: ${record.allergies.join(', ')}`;
    try {
      await navigator.clipboard.writeText(summary);
      onNotify('Póliza y ficha médica copiadas');
    } catch {
      onNotify(`Póliza: ${INSURANCE_INFO.policy}`);
    }
  };

  return (
    <DraggableBottomSheet
      open={open}
      onClose={onClose}
      ariaLabel="Modo Emergencia y Botiquín familiar"
      enableSnapPoints
      initialSnap="full"
    >
      <div className="space-y-4">
        {/* Header */}
        <div className="flex items-start justify-between gap-2">
          <div className="flex items-center gap-3 min-w-0">
            <div className="w-11 h-11 rounded-2xl bg-[#FFF0EB] dark:bg-[#4A1D15] text-[#C2410C] dark:text-[#FFA28B] border border-[#EA580C]/25 flex items-center justify-center shrink-0">
              <HeartPulse className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h2 className="type-section text-[#B83B1F] dark:text-[#FFA28B]">
                Emergencia y Botiquín
              </h2>
              <p className="type-body-sm text-[#465363] dark:text-[#C8D9EF]">
                Llamada directa en 1 toque y datos médicos clave
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar modo emergencia"
            className="press-spring min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#C8D9EF] cursor-pointer"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Child selector pills */}
        <div className="grid grid-cols-2 gap-2">
          {(['sofia', 'mateo'] as ChildId[]).map((cid) => {
            const active = selectedChild === cid;
            return (
              <button
                key={cid}
                type="button"
                onClick={() => {
                  triggerAndroidHaptic('tap');
                  setSelectedChild(cid);
                }}
                className={`press-spring min-h-[48px] px-3 rounded-2xl flex items-center justify-center gap-2 type-body-sm font-bold cursor-pointer ${
                  active ? 'ui-glass-btn-primary' : 'ui-glass-btn-secondary'
                }`}
              >
                <ChildAvatar childId={cid} size="sm" />
                <span>{CHILDREN[cid].name}</span>
              </button>
            );
          })}
        </div>

        {/* Critical Medical Summary Card */}
        <div className="ui-card space-y-3">
          <div className="flex items-center justify-between gap-2">
            <div>
              <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                Ficha médica rápida
              </div>
              <div className="type-card text-[#0B1526] dark:text-white mt-0.5">
                {childProfile.name} · {childProfile.age} años
              </div>
            </div>
            <span className="px-3 py-1.5 rounded-xl bg-[#FFF0EB] dark:bg-[#4A1D15] text-[#B83B1F] dark:text-[#FFA28B] font-display font-bold text-[0.95rem] tabular-nums border border-[#EA580C]/25">
              Tipo {record.bloodType}
            </span>
          </div>

          <div className="ui-surface-muted p-3.5 space-y-2">
            <div className="flex items-center gap-2 type-label text-[#B83B1F] dark:text-[#FFA28B]">
              <AlertTriangle className="w-4 h-4 shrink-0" />
              <span>Alergias registradas</span>
            </div>
            <p className="type-body-sm font-semibold text-[#0B1526] dark:text-white">
              {record.allergies.join(' · ')}
            </p>
            <div className="grid grid-cols-2 gap-2 pt-2 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 type-label text-[#465363] dark:text-[#C8D9EF]">
              <span>Peso: {record.weightKg}</span>
              <span>Estatura: {record.heightCm}</span>
            </div>
          </div>

          {/* Insurance Policy */}
          <div className="ui-surface-muted p-3.5 space-y-2">
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <div className="type-section-label text-[#1E3A8A] dark:text-[#93C5FD]">
                  Seguro médico
                </div>
                <div className="type-body-sm font-bold text-[#0B1526] dark:text-white mt-0.5">
                  {INSURANCE_INFO.provider}
                </div>
                <div className="type-label text-[#465363] dark:text-[#C8D9EF] tabular-nums mt-0.5">
                  Póliza: {INSURANCE_INFO.policy}
                </div>
                <div className="type-label text-[#465363] dark:text-[#C8D9EF] mt-0.5">
                  {INSURANCE_INFO.hospital}
                </div>
              </div>
              <button
                type="button"
                onClick={handleCopyPolicy}
                aria-label="Copiar póliza y ficha médica"
                className="press-spring min-w-[44px] min-h-[44px] rounded-xl ui-glass-icon-btn text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center shrink-0 cursor-pointer"
              >
                <Copy className="w-4 h-4" />
              </button>
            </div>
            <a
              href={INSURANCE_INFO.dialHref}
              onClick={() => triggerAndroidHaptic('confirm')}
              className="press-spring min-h-[44px] w-full rounded-xl ui-glass-btn-secondary type-label font-bold flex items-center justify-center gap-2"
            >
              <Phone className="w-4 h-4" />
              <span>Llamar a cabina de seguro ({INSURANCE_INFO.emergencyPhone})</span>
            </a>
          </div>
        </div>

        {/* 1-Tap Direct Android Phone Call List */}
        <div className="space-y-2">
          <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE] px-1">
            Teléfonos clave · Llamar en 1 toque
          </div>
          <div className="space-y-2">
            {EMERGENCY_CONTACTS.map((c) => {
              const Icon = c.Icon;
              return (
                <a
                  key={c.id}
                  href={c.dialHref}
                  onClick={() => triggerAndroidHaptic(c.urgent ? 'warning' : 'confirm')}
                  className={`press-spring w-full min-h-[64px] p-3.5 rounded-[22px] flex items-center justify-between gap-3 border transition-colors ${
                    c.urgent
                      ? 'bg-[#B83B1F] dark:bg-[#C2410C] border-white/35 text-white shadow-[0_12px_28px_rgba(184,59,31,0.32)]'
                      : 'ui-card !p-3.5'
                  }`}
                >
                  <div className="flex items-center gap-3 min-w-0">
                    <span
                      className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                        c.urgent
                          ? 'bg-white/20 text-white'
                          : 'bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#93C5FD]'
                      }`}
                    >
                      <Icon className="w-5 h-5" />
                    </span>
                    <div className="min-w-0">
                      <div className="type-body-sm font-bold leading-tight truncate">
                        {c.label}
                      </div>
                      <div
                        className={`type-label mt-0.5 truncate ${
                          c.urgent ? 'text-white/90' : 'text-[#465363] dark:text-[#C8D9EF]'
                        }`}
                      >
                        {c.detail}
                      </div>
                    </div>
                  </div>

                  <span
                    className={`min-h-[40px] px-3 rounded-xl font-display font-bold text-[0.8rem] tabular-nums inline-flex items-center gap-1.5 shrink-0 ${
                      c.urgent
                        ? 'bg-white text-[#B83B1F]'
                        : 'ui-glass-btn-primary text-white'
                    }`}
                  >
                    <Phone className="w-3.5 h-3.5" />
                    <span>{c.phone}</span>
                  </span>
                </a>
              );
            })}
          </div>
        </div>
      </div>
    </DraggableBottomSheet>
  );
}
