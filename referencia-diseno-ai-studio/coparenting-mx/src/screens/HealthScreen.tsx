import {
  AlertCircle,
  Calendar,
  Check,
  Clock,
  FileText,
  HeartHandshake,
  Phone,
  ShieldAlert,
  Stethoscope,
  Syringe,
} from 'lucide-react';
import { motion } from 'motion/react';
import { useState } from 'react';
import { ChildAvatar } from '../components/ChildAvatar';
import { ChildFilterTabs } from '../components/ChildFilterTabs';
import {
  AnimatedCount,
  EASE_OUT_SOFT,
  REDUCED_FADE_TRANSITION,
  SPRING_HERO,
  SPRING_SHARED,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import { CHILDREN, HEALTH_RECORDS } from '../data/mockData';
import type { ChildId } from '../types';

interface HealthScreenProps {
  onBack: () => void;
}

export function HealthScreen({ onBack }: HealthScreenProps) {
  const [selectedChild, setSelectedChild] = useState<ChildId>('sofia');
  const reduced = usePrefersReducedMotion();
  const child = CHILDREN[selectedChild];
  const record = HEALTH_RECORDS[selectedChild];

  const parsedWeight = Number.parseFloat(record.weightKg);
  const parsedHeight = Number.parseFloat(record.heightCm);
  const appliedVaccinesCount = record.vaccines.filter((v) => v.status === 'Aplicada').length;
  const activeAllergies = record.allergies.filter(
    (item) => !item.toLowerCase().includes('ninguna')
  );
  const nextAppointment = record.appointments[0];
  const gentleReminder =
    selectedChild === 'sofia'
      ? `Todo en orden con calma: el esquema principal de Sofía está al día y su siguiente revisión (${nextAppointment?.title.toLowerCase() ?? 'preventiva'}) es el ${nextAppointment?.date.toLowerCase() ?? 'próximo mes'}.`
      : `Qué tranquilidad: Mateo está recuperado y su siguiente control (${nextAppointment?.title.toLowerCase() ?? 'preventivo'}) es hasta el ${nextAppointment?.date.toLowerCase() ?? 'próximo mes'}.`;

  return (
    <div className="pb-[220px]">
      <ScreenHeader
        title="Salud pediátrica"
        subtitle="Expediente médico de Sofía y Mateo"
        onBack={onBack}
      />

      <div className="px-4 pt-4 space-y-6">
        <StaggerItem index={0} tier="subtle">
          <ChildFilterTabs
            value={selectedChild}
            onChange={(v) => setSelectedChild(v === 'mateo' ? 'mateo' : 'sofia')}
            hideTodos
          />
        </StaggerItem>

        {/* AI Mental Wellness pattern: Gentle contextual reminder */}
        <StaggerItem key={`calm-reminder-${selectedChild}`} index={0} tier="subtle">
          <div className="ui-surface-muted p-4 flex items-start gap-3">
            <HeartHandshake
              className="w-5 h-5 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0 mt-0.5"
              aria-hidden="true"
            />
            <div className="space-y-0.5">
              <div className="type-label text-[#1E3A8A] dark:text-[#93C5FD]">
                Recordatorio tranquilo
              </div>
              <p className="type-body-sm text-[#374151] dark:text-[#D5DFEC] leading-relaxed">
                {gentleReminder}
              </p>
            </div>
          </div>
        </StaggerItem>

        {/* Profile & Growth Metrics — Shared child-chip continuity between Sofía & Mateo */}
        <StaggerItem key={`profile-${selectedChild}`} index={0} tier="hero">
          <motion.section
            layout={!reduced}
            layoutId={reduced ? undefined : `child-view-${selectedChild}`}
            transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
            className="ui-card space-y-4"
          >
            <div className="flex items-center gap-4">
              <ChildAvatar
                key={selectedChild}
                childId={selectedChild}
                size="lg"
                animateEntry
                gentleFloat
              />
              <div className="min-w-0">
                <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                  {child.name} ({child.age} años)
                </h2>
                <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                  Última revisión: {record.lastCheckup} · Tipo de sangre {record.bloodType}
                </p>
              </div>
            </div>

            <div className="grid grid-cols-3 gap-2">
              <motion.div
                initial={reduced ? false : { opacity: 0, y: 8, scale: 0.97 }}
                animate={{ opacity: 1, y: 0, scale: 1 }}
                transition={
                  reduced
                    ? { duration: 0 }
                    : { ...SPRING_HERO, delay: 0.05, opacity: { duration: 0.2, delay: 0.05 } }
                }
                className="ui-surface-muted p-4 text-center"
              >
                <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">Peso</div>
                <div className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  {Number.isFinite(parsedWeight) ? (
                    <AnimatedCount
                      value={parsedWeight}
                      decimals={record.weightKg.includes('.') ? 1 : 0}
                      suffix=" kg"
                      durationMs={520}
                    />
                  ) : (
                    record.weightKg
                  )}
                </div>
              </motion.div>
              <motion.div
                initial={reduced ? false : { opacity: 0, y: 8, scale: 0.97 }}
                animate={{ opacity: 1, y: 0, scale: 1 }}
                transition={
                  reduced
                    ? { duration: 0 }
                    : { ...SPRING_HERO, delay: 0.1, opacity: { duration: 0.2, delay: 0.1 } }
                }
                className="ui-surface-muted p-4 text-center"
              >
                <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  Estatura
                </div>
                <div className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  {Number.isFinite(parsedHeight) ? (
                    <AnimatedCount
                      value={parsedHeight}
                      decimals={record.heightCm.includes('.') ? 1 : 0}
                      suffix=" cm"
                      durationMs={520}
                    />
                  ) : (
                    record.heightCm
                  )}
                </div>
              </motion.div>
              <motion.div
                initial={reduced ? false : { opacity: 0, y: 8, scale: 0.97 }}
                animate={{ opacity: 1, y: 0, scale: 1 }}
                transition={
                  reduced
                    ? { duration: 0 }
                    : { ...SPRING_HERO, delay: 0.15, opacity: { duration: 0.2, delay: 0.15 } }
                }
                className="ui-surface-muted p-4 text-center"
              >
                <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">Sangre</div>
                <div className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] mt-1">
                  {record.bloodType}
                </div>
              </motion.div>
            </div>

            <div className="type-body-sm text-[#374151] dark:text-[#D5DFEC] ui-surface-muted p-4 flex items-start gap-2.5">
              <FileText className="w-4 h-4 text-[#4E5B6B] dark:text-[#9DB3CE] shrink-0 mt-0.5" />
              <span>
                {record.notes.trim()
                  ? record.notes
                  : `Sin notas médicas adicionales para ${child.name} por ahora. Todo marcha con calma.`}
              </span>
            </div>
          </motion.section>
        </StaggerItem>

        {/* Pediatra — Single Primary Action (call pediatrician) */}
        <StaggerItem key={`ped-${selectedChild}`} index={1} tier="primary">
          <section className="ui-card space-y-4">
            <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD]">
              <Stethoscope className="w-5 h-5 shrink-0" />
              <h3 className="type-section">Pediatra de cabecera</h3>
            </div>
            <div className="flex flex-wrap items-center justify-between gap-4">
              <div className="min-w-0">
                <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                  {record.pediatrician.name}
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                  {record.pediatrician.clinic}
                </div>
              </div>
              <a
                href={`tel:${record.pediatrician.phone.replace(/\s+/g, '')}`}
                className="press-spring min-h-[48px] px-4 rounded-2xl ui-glass-btn-primary type-body-sm font-semibold flex items-center gap-2 shrink-0"
              >
                <Phone className="w-4 h-4" />
                <span className="tabular-nums">{record.pediatrician.phone}</span>
              </a>
            </div>
          </section>
        </StaggerItem>

        {/* Alergias — Amber reserved strictly for active alerts; calm empty state when none */}
        <StaggerItem key={`alergias-${selectedChild}`} index={2} tier="primary">
          <section className="ui-card space-y-4">
            <div
              className={`flex items-center gap-2 ${
                activeAllergies.length > 0
                  ? 'text-[#92400E] dark:text-[#FDE68A]'
                  : 'text-[#1E3A8A] dark:text-[#93C5FD]'
              }`}
            >
              <ShieldAlert className="w-5 h-5 shrink-0" />
              <h3 className="type-section">Alergias y cuidados</h3>
            </div>
            {activeAllergies.length > 0 ? (
              <ul className="space-y-2">
                {activeAllergies.map((item) => (
                  <li
                    key={item}
                    className="ui-surface-amber rounded-xl p-4 type-body-sm font-semibold flex items-start gap-2.5"
                  >
                    <AlertCircle className="w-4 h-4 shrink-0 mt-0.5" />
                    <span>{item}</span>
                  </li>
                ))}
              </ul>
            ) : (
              <div className="ui-surface-muted p-4 space-y-1">
                <div className="type-card text-[#1E3A8A] dark:text-[#93C5FD]">
                  Sin alergias registradas
                </div>
                <p className="type-body-sm text-[#465363] dark:text-[#C8D6E8] leading-relaxed">
                  Qué tranquilidad: {child.name} no tiene alergias registradas en este expediente.
                  Ambos padres podrán consultar cualquier cambio aquí mismo.
                </p>
              </div>
            )}
          </section>
        </StaggerItem>

        {/* Próximas citas */}
        <StaggerItem key={`citas-${selectedChild}`} index={3} tier="secondary" revealOnScroll>
          <section className="ui-card space-y-4">
            <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD]">
              <Calendar className="w-5 h-5 shrink-0" />
              <h3 className="type-section">Próximas citas</h3>
            </div>
            {record.appointments.length === 0 ? (
              <div className="ui-surface-muted p-4 space-y-1">
                <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                  Sin citas próximas por ahora
                </div>
                <p className="type-body-sm text-[#465363] dark:text-[#C8D6E8] leading-relaxed">
                  Cuando agenden la siguiente revisión de {child.name}, aparecerá aquí para que
                  Mariana y Carlos estén sincronizados.
                </p>
              </div>
            ) : (
              <div className="space-y-2">
                {record.appointments.map((apt, idx) => (
                  <motion.div
                    key={apt.id}
                    initial={reduced ? { opacity: 0 } : { opacity: 0, y: 8 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={
                      reduced
                        ? REDUCED_FADE_TRANSITION
                        : {
                            duration: 0.26,
                            delay: 0.06 + idx * 0.055,
                            ease: EASE_OUT_SOFT,
                          }
                    }
                    className="ui-surface-muted p-4 space-y-1"
                  >
                    <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                      {apt.title}
                    </div>
                    <div className="type-body-sm font-semibold text-[#1E3A8A] dark:text-[#93C5FD]">
                      {apt.date} · {apt.time}
                    </div>
                    <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF]">
                      {apt.doctor} · {apt.location}
                    </div>
                  </motion.div>
                ))}
              </div>
            )}
          </section>
        </StaggerItem>

        {/* Vacunas */}
        <StaggerItem key={`vacunas-${selectedChild}`} index={4} tier="subtle" revealOnScroll>
          <section className="ui-card space-y-4">
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD] min-w-0">
                <Syringe className="w-5 h-5 shrink-0" />
                <h3 className="type-section">Esquema de vacunas</h3>
              </div>
              <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums shrink-0">
                <AnimatedCount value={appliedVaccinesCount} durationMs={420} />/
                {record.vaccines.length} aplicadas
              </span>
            </div>
            <div className="divide-y divide-[#1E3A8A]/10 dark:divide-[#93C5FD]/14">
              {record.vaccines.map((vac, idx) => (
                <motion.div
                  key={vac.id}
                  initial={reduced ? false : { opacity: 0, y: 8 }}
                  animate={{ opacity: 1, y: 0 }}
                  transition={{
                    duration: reduced ? 0 : 0.24,
                    delay: reduced ? 0 : 0.05 + idx * 0.045,
                    ease: EASE_OUT_SOFT,
                  }}
                  className="py-4 first:pt-0 last:pb-0 flex items-start justify-between gap-4"
                >
                  <div className="min-w-0">
                    <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                      {vac.name}
                    </div>
                    <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                      {vac.dose} · {vac.date}
                    </div>
                  </div>
                  <span
                    className={`inline-flex items-center gap-1 type-label shrink-0 mt-1 ${
                      vac.status === 'Aplicada'
                        ? 'text-[#1E3A8A] dark:text-[#93C5FD]'
                        : 'text-[#92400E] dark:text-[#FCD34D]'
                    }`}
                  >
                    {vac.status === 'Aplicada' ? (
                      <>
                        <Check className="w-3.5 h-3.5 shrink-0" strokeWidth={2.8} />
                        <span>Aplicada</span>
                      </>
                    ) : (
                      <>
                        <Clock className="w-3.5 h-3.5 shrink-0" />
                        <span>Próxima</span>
                      </>
                    )}
                  </span>
                </motion.div>
              ))}
            </div>
          </section>
        </StaggerItem>
      </div>
    </div>
  );
}

