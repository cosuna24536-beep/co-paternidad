import {
  CheckCircle2,
  FileBadge,
  FileCheck2,
  FileText,
  FolderOpen,
  GraduationCap,
  HeartPulse,
  Search,
  X,
  type LucideIcon,
} from 'lucide-react';
import { AnimatePresence, motion } from 'motion/react';
import { useEffect, useState } from 'react';
import { ChildFilterTabs } from '../components/ChildFilterTabs';
import {
  AnimatedCount,
  EmptyStateCard,
  SPRING_SHEET,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import { CHILDREN, FAMILY_DOCUMENTS } from '../data/mockData';
import type { ChildFilter, FamilyDocument } from '../types';

interface DocumentsScreenProps {
  onBack: () => void;
}

function normalizeSearch(value: string): string {
  return value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .trim();
}

function getDocumentIcon(doc: FamilyDocument): LucideIcon {
  const cat = normalizeSearch(doc.category);
  const title = normalizeSearch(doc.title);
  if (cat.includes('salud') || title.includes('cartilla') || title.includes('vacuna')) {
    return HeartPulse;
  }
  if (cat.includes('escuela') || title.includes('boleta') || title.includes('constancia')) {
    return GraduationCap;
  }
  if (title.includes('curp') || cat.includes('identidad')) {
    return FileCheck2;
  }
  if (cat.includes('registro') || title.includes('acta')) {
    return FileBadge;
  }
  return FileText;
}

export function DocumentsScreen({ onBack }: DocumentsScreenProps) {
  const [childFilter, setChildFilter] = useState<ChildFilter>('todos');
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedDoc, setSelectedDoc] = useState<FamilyDocument | null>(null);
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    if (!selectedDoc) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        setSelectedDoc(null);
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [selectedDoc]);

  const normalizedQuery = normalizeSearch(searchQuery);

  const filteredDocs = FAMILY_DOCUMENTS.filter((doc) => {
    const matchesChild =
      childFilter === 'todos' || doc.child === childFilter || doc.child === 'todos';
    if (!matchesChild) return false;
    if (!normalizedQuery) return true;

    const childLabel =
      doc.child === 'todos' ? 'Sofía y Mateo' : CHILDREN[doc.child].name;
    const haystack = normalizeSearch(
      `${doc.title} ${doc.category} ${childLabel} ${doc.summary}`
    );
    return haystack.includes(normalizedQuery);
  });

  return (
    <div className="pb-[220px]">
      <ScreenHeader
        title="Documentos"
        subtitle="Carpeta familiar compartida y ordenada"
        onBack={onBack}
      />

      <div className="px-4 pt-4 space-y-6">
        {/* Filter + live search grouped tightly by proximity */}
        <div className="space-y-2">
          <StaggerItem index={0} tier="subtle">
            <ChildFilterTabs value={childFilter} onChange={setChildFilter} />
          </StaggerItem>

          <StaggerItem index={1} tier="subtle">
            <div className="relative flex items-center">
              <Search
                aria-hidden="true"
                className="pointer-events-none absolute left-4 w-4 h-4 text-[#465363] dark:text-[#A5B9D2]"
              />
              <input
                type="search"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Buscar documentos..."
                aria-label="Buscar documentos por título o hijo"
                className="ui-input-md w-full h-12 !pl-11 !pr-12 type-body-sm"
              />
              {searchQuery && (
                <button
                  type="button"
                  onClick={() => setSearchQuery('')}
                  aria-label="Limpiar búsqueda de documentos"
                  className="press-spring absolute right-0 min-w-[48px] min-h-[48px] rounded-2xl flex items-center justify-center text-[#465363] dark:text-[#C8D6E8] hover:text-[#1E3A8A] dark:hover:text-[#93C5FD] cursor-pointer"
                >
                  <X className="w-4 h-4" />
                </button>
              )}
            </div>
          </StaggerItem>
        </div>

        <StaggerItem index={0} tier="hero">
          <div className="ui-surface-muted p-4 type-body-sm text-[#1F2933] dark:text-[#E8EEF6] flex items-start gap-2.5">
            <FolderOpen className="w-4 h-4 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0 mt-0.5" />
            <span>
              Todos los documentos importantes de Sofía y Mateo disponibles para consultar rápido en
              trámites escolares o citas médicas.
            </span>
          </div>
        </StaggerItem>

        <StaggerItem index={1} tier="subtle">
          <div className="flex items-center justify-between gap-2 px-1">
            <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums">
              <AnimatedCount value={filteredDocs.length} durationMs={380} />{' '}
              {filteredDocs.length === 1 ? 'documento disponible' : 'documentos disponibles'}
              {filteredDocs.length !== FAMILY_DOCUMENTS.length
                ? ` de ${FAMILY_DOCUMENTS.length}`
                : ''}
            </span>
            <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD]">Vigentes</span>
          </div>
        </StaggerItem>

        <div className="space-y-2">
          {filteredDocs.length === 0 ? (
            <StaggerItem index={2} tier="primary">
              <EmptyStateCard
                variant="documents"
                title={
                  normalizedQuery
                    ? `Sin resultados para «${searchQuery.trim()}»`
                    : 'Carpeta sin documentos en este filtro'
                }
                description={
                  normalizedQuery
                    ? 'Intenta con otro título o nombre (ej. acta, CURP, cartilla, Sofía o Mateo).'
                    : 'Cambia a Todos para revisar las actas, CURP y cartillas guardadas.'
                }
                actionLabel={normalizedQuery ? 'Limpiar búsqueda' : 'Ver todos'}
                onAction={() => {
                  setSearchQuery('');
                  if (!normalizedQuery) setChildFilter('todos');
                }}
              />
            </StaggerItem>
          ) : (
            filteredDocs.map((doc, idx) => {
              const DocIcon = getDocumentIcon(doc);
              return (
              <StaggerItem key={doc.id} index={idx} stepSec={0.048} tier="secondary">
                <button
                  type="button"
                  onClick={() => setSelectedDoc(doc)}
                  className="ui-card-interactive w-full min-h-[72px] text-left p-4 hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35 flex items-center justify-between gap-4 cursor-pointer"
                >
                  <div className="flex items-center gap-4 min-w-0">
                    <div className="ui-icon-neutral w-11 h-11 rounded-xl flex items-center justify-center shrink-0">
                      <DocIcon className="w-5 h-5" />
                    </div>
                    <div className="min-w-0">
                      <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                        {doc.title}
                      </div>
                      <div className="type-body-sm text-[#465363] dark:text-[#A5B9D2] mt-1">
                        {doc.category} · {doc.updatedAt}
                      </div>
                    </div>
                  </div>
                  <div className="flex items-center gap-1 type-label text-[#1E3A8A] dark:text-[#93C5FD] shrink-0">
                    <CheckCircle2 className="w-4 h-4 shrink-0" />
                    <span>{doc.status}</span>
                  </div>
                </button>
              </StaggerItem>
              );
            })
          )}
        </div>
      </div>

      {/* Document Preview Modal with spring entrance */}
      <AnimatePresence>
        {selectedDoc && (
          <motion.div
            key="doc-backdrop"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: reduced ? 0.1 : 0.2 }}
            className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-[#08101E]/45 dark:bg-black/65 backdrop-blur-[3px]"
            onClick={() => setSelectedDoc(null)}
            role="dialog"
            aria-modal="true"
            aria-label={selectedDoc.title}
          >
            <motion.div
              key="doc-modal"
              initial={reduced ? { opacity: 0 } : { opacity: 0, scale: 0.92, y: 18 }}
              animate={{ opacity: 1, scale: 1, y: 0 }}
              exit={reduced ? { opacity: 0 } : { opacity: 0, scale: 0.94, y: 12 }}
              transition={reduced ? { duration: 0.1 } : SPRING_SHEET}
              className="ui-glass-sheet w-full max-w-[380px] rounded-2xl p-6 space-y-4"
              onClick={(e) => e.stopPropagation()}
            >
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD]">
                  <FileText className="w-5 h-5 shrink-0" />
                  <span className="type-card">Vista de documento</span>
                </div>
                <button
                  type="button"
                  onClick={() => setSelectedDoc(null)}
                  aria-label="Cerrar documento"
                  className="press-spring min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#C8D6E8] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 cursor-pointer"
                >
                  <X className="w-5 h-5" />
                </button>
              </div>

              <div className="ui-card p-4 space-y-4">
                {(() => {
                  const SelectedDocIcon = getDocumentIcon(selectedDoc);
                  return (
                    <div className="ui-icon-neutral w-12 h-12 rounded-xl flex items-center justify-center">
                      <SelectedDocIcon className="w-6 h-6" />
                    </div>
                  );
                })()}
                <h3 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                  {selectedDoc.title}
                </h3>
                <p className="type-body-sm text-[#374151] dark:text-[#D5DFEC]">
                  {selectedDoc.summary}
                </p>
                <div className="pt-4 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 space-y-1 type-body-sm text-[#465363] dark:text-[#A5B9D2]">
                  <div>
                    Titular:{' '}
                    <strong className="text-[#1F2933] dark:text-[#F4F1EA]">
                      {selectedDoc.child === 'todos'
                        ? 'Sofía y Mateo'
                        : CHILDREN[selectedDoc.child].name}
                    </strong>
                  </div>
                  <div>
                    Referencia:{' '}
                    <strong className="text-[#1F2933] dark:text-[#F4F1EA]">
                      {selectedDoc.folio}
                    </strong>
                  </div>
                  <div className="flex items-center gap-1.5 flex-wrap">
                    <span>Estado:</span>
                    <strong className="inline-flex items-center gap-1 text-[#1E3A8A] dark:text-[#93C5FD]">
                      <CheckCircle2 className="w-4 h-4 shrink-0" />
                      <span>{selectedDoc.status}</span>
                    </strong>
                  </div>
                </div>
              </div>

              <button
                type="button"
                onClick={() => setSelectedDoc(null)}
                className="press-spring w-full min-h-[48px] rounded-2xl ui-glass-btn-primary type-body-sm font-semibold cursor-pointer"
              >
                Listo
              </button>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

