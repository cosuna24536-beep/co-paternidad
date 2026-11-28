import {
  CalendarDays,
  Check,
  Copy,
  MessageSquareShare,
  Share2,
  Wallet,
  X,
} from 'lucide-react';
import { useEffect, useState } from 'react';
import type { Expense } from '../types';
import {
  buildWhatsAppBalanceSummary,
  buildWhatsAppUrl,
  buildWhatsAppWeekSummary,
  triggerAndroidHaptic,
} from '../utils/androidMobile';
import { DraggableBottomSheet } from './MotionPrimitives';

export type WhatsAppSummaryMode = 'balance' | 'semana';

interface WhatsAppShareSheetProps {
  open: boolean;
  initialMode?: WhatsAppSummaryMode;
  expenses: Expense[];
  partialPaidMxn: number;
  onClose: () => void;
  onNotify: (msg: string) => void;
}

export function WhatsAppShareSheet({
  open,
  initialMode = 'balance',
  expenses,
  partialPaidMxn,
  onClose,
  onNotify,
}: WhatsAppShareSheetProps) {
  const [mode, setMode] = useState<WhatsAppSummaryMode>(initialMode);
  const [copied, setCopied] = useState(false);

  useEffect(() => {
    if (open) {
      setMode(initialMode);
      setCopied(false);
    }
  }, [open, initialMode]);

  const messageText =
    mode === 'balance'
      ? buildWhatsAppBalanceSummary(expenses, partialPaidMxn)
      : buildWhatsAppWeekSummary();

  const whatsappHref = buildWhatsAppUrl(messageText);

  const handleCopy = async () => {
    triggerAndroidHaptic('confirm');
    try {
      await navigator.clipboard.writeText(messageText);
      setCopied(true);
      onNotify('Resumen copiado listo para pegar en WhatsApp');
      window.setTimeout(() => setCopied(false), 1800);
    } catch {
      onNotify('Texto listo para enviar por WhatsApp');
    }
  };

  const handleNativeShare = async () => {
    triggerAndroidHaptic('confirm');
    if (typeof navigator !== 'undefined' && typeof navigator.share === 'function') {
      try {
        await navigator.share({
          title:
            mode === 'balance'
              ? 'Resumen de gastos 50/50 · CoParenting MX'
              : 'Calendario semanal · CoParenting MX',
          text: messageText,
        });
        onClose();
        return;
      } catch {
        // User cancelled or blocked inside iframe — fall back smoothly to copy
      }
    }
    await handleCopy();
  };

  return (
    <DraggableBottomSheet
      open={open}
      onClose={onClose}
      ariaLabel="Compartir resumen por WhatsApp"
      enableSnapPoints
    >
      <div className="space-y-4">
        <div className="flex items-start justify-between gap-2">
          <div className="flex items-center gap-3 min-w-0">
            <div className="w-11 h-11 rounded-2xl bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1D4ED8] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
              <MessageSquareShare className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Compartir por WhatsApp
              </h2>
              <p className="type-body-sm text-[#465363] dark:text-[#C8D9EF]">
                Texto limpio y neutral en 1 toque para Carlos
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar ventana de WhatsApp"
            className="press-spring min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#C8D9EF] cursor-pointer"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Toggle Balance vs Semana */}
        <div className="grid grid-cols-2 gap-2">
          <button
            type="button"
            onClick={() => {
              triggerAndroidHaptic('tap');
              setMode('balance');
            }}
            className={`press-spring min-h-[48px] px-3 rounded-2xl type-body-sm font-bold flex items-center justify-center gap-2 cursor-pointer ${
              mode === 'balance' ? 'ui-glass-btn-primary' : 'ui-glass-btn-secondary'
            }`}
          >
            <Wallet className="w-4 h-4 shrink-0" />
            <span>Balance mensual</span>
          </button>
          <button
            type="button"
            onClick={() => {
              triggerAndroidHaptic('tap');
              setMode('semana');
            }}
            className={`press-spring min-h-[48px] px-3 rounded-2xl type-body-sm font-bold flex items-center justify-center gap-2 cursor-pointer ${
              mode === 'semana' ? 'ui-glass-btn-primary' : 'ui-glass-btn-secondary'
            }`}
          >
            <CalendarDays className="w-4 h-4 shrink-0" />
            <span>Semana actual</span>
          </button>
        </div>

        {/* Message Preview */}
        <div className="ui-card space-y-2">
          <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
            Vista previa del mensaje
          </div>
          <pre className="whitespace-pre-wrap font-sans type-body-sm text-[#0B1526] dark:text-[#F1F5F9] leading-relaxed max-h-[240px] overflow-y-auto">
            {messageText}
          </pre>
        </div>

        {/* 1-Tap Android Share / WhatsApp / Copy Actions */}
        <div className="space-y-2">
          <a
            href={whatsappHref}
            target="_blank"
            rel="noopener noreferrer"
            onClick={() => {
              triggerAndroidHaptic('confirm');
              onNotify('Abriendo resumen para WhatsApp');
            }}
            className="press-spring ui-btn-md ui-glass-btn-primary w-full type-body font-bold"
          >
            <MessageSquareShare className="w-5 h-5 shrink-0" />
            <span>Enviar por WhatsApp</span>
          </a>

          <div className="grid grid-cols-2 gap-2">
            <button
              type="button"
              onClick={handleNativeShare}
              className="press-spring ui-btn-md ui-glass-btn-secondary type-body-sm font-semibold cursor-pointer"
            >
              <Share2 className="w-4 h-4 shrink-0" />
              <span>Compartir Android</span>
            </button>
            <button
              type="button"
              onClick={handleCopy}
              className="press-spring ui-btn-md ui-glass-btn-secondary type-body-sm font-semibold cursor-pointer"
            >
              {copied ? (
                <>
                  <Check className="w-4 h-4 shrink-0 text-[#1D4ED8] dark:text-[#93C5FD]" />
                  <span>¡Copiado!</span>
                </>
              ) : (
                <>
                  <Copy className="w-4 h-4 shrink-0" />
                  <span>Copiar texto</span>
                </>
              )}
            </button>
          </div>
        </div>
      </div>
    </DraggableBottomSheet>
  );
}
