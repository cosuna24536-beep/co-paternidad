import { LayoutGroup, motion } from 'motion/react';
import { useId } from 'react';
import type { ChildFilter } from '../types';
import { ChildAvatar } from './ChildAvatar';
import { SPRING_NAV, usePrefersReducedMotion } from './MotionPrimitives';

interface ChildFilterTabsProps {
  value: ChildFilter;
  onChange: (next: ChildFilter) => void;
  hideTodos?: boolean;
}

export function ChildFilterTabs({ value, onChange, hideTodos = false }: ChildFilterTabsProps) {
  const reduced = usePrefersReducedMotion();
  const groupId = useId();
  const options: { id: ChildFilter; label: string }[] = hideTodos
    ? [
        { id: 'sofia', label: 'Sofía' },
        { id: 'mateo', label: 'Mateo' },
      ]
    : [
        { id: 'todos', label: 'Todos' },
        { id: 'sofia', label: 'Sofía' },
        { id: 'mateo', label: 'Mateo' },
      ];

  return (
    <LayoutGroup id={`child-filter-${groupId}`}>
      <div
        role="tablist"
        aria-label="Filtrar por hijo"
        className="ui-glass-track flex items-center gap-1.5 p-1 rounded-2xl"
      >
        {options.map((option) => {
          const active = value === option.id;
          return (
            <button
              key={option.id}
              type="button"
              role="tab"
              aria-selected={active}
              onClick={() => onChange(option.id)}
              className={`ui-chip-md press-spring relative flex-1 min-w-0 !px-2 type-body-sm font-semibold whitespace-nowrap cursor-pointer focus-visible:outline-2 focus-visible:outline-[#1E3A8A] dark:focus-visible:outline-[#93C5FD] ${
                active
                  ? 'text-white'
                  : 'text-[#374151] dark:text-[#D5DFEC] hover:bg-white/45 dark:hover:bg-white/8 hover:text-[#1E3A8A] dark:hover:text-[#93C5FD]'
              }`}
            >
              {active && (
                <motion.span
                  layoutId={reduced ? undefined : `child-filter-pill-${groupId}`}
                  transition={reduced ? { duration: 0 } : SPRING_NAV}
                  aria-hidden="true"
                  className="absolute inset-0 rounded-xl ui-glass-btn-primary z-0"
                />
              )}
              {option.id !== 'todos' && (
                <span className="relative z-10 inline-flex">
                  <ChildAvatar
                    childId={option.id}
                    size="sm"
                    ringClassName={
                      active
                        ? 'w-6 h-6 ring-2 ring-white/85'
                        : 'w-6 h-6 ring-1 ring-[#1E3A8A]/15 dark:ring-[#93C5FD]/30'
                    }
                  />
                </span>
              )}
              <span className="relative z-10">{option.label}</span>
            </button>
          );
        })}
      </div>
    </LayoutGroup>
  );
}
