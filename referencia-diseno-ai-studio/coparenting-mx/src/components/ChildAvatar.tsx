import { motion } from 'motion/react';
import { useState } from 'react';
import { CHILDREN } from '../data/mockData';
import type { ChildId } from '../types';
import { SPRING_HERO, usePrefersReducedMotion } from './MotionPrimitives';

interface ChildAvatarProps {
  childId: ChildId;
  size?: 'sm' | 'md' | 'lg';
  ringClassName?: string;
  animateEntry?: boolean;
  gentleFloat?: boolean;
}

const SIZE_MAP = {
  sm: 'w-8 h-8 text-xs',
  md: 'w-12 h-12 text-base',
  lg: 'w-16 h-16 text-xl',
};

export function ChildAvatar({
  childId,
  size = 'md',
  ringClassName = 'ring-2 ring-white dark:ring-[#93C5FD]/35',
  animateEntry = false,
  gentleFloat = false,
}: ChildAvatarProps) {
  const [failed, setFailed] = useState(false);
  const reduced = usePrefersReducedMotion();
  const child = CHILDREN[childId];
  const floatClass = gentleFloat && !reduced ? 'animate-gentle-float' : '';

  const content = failed ? (
    <div
      className={`${SIZE_MAP[size]} ${ringClassName} rounded-full flex items-center justify-center font-display font-bold shrink-0 shadow-sm`}
      style={{ backgroundColor: child.accentBg, color: child.accentText }}
      aria-label={`Avatar de ${child.name}`}
    >
      {child.name.charAt(0)}
    </div>
  ) : (
    <img
      src={child.avatar}
      alt={`Ilustración de ${child.name}, ${child.age} años`}
      referrerPolicy="no-referrer"
      onError={() => setFailed(true)}
      className={`${SIZE_MAP[size]} ${ringClassName} rounded-full object-cover shrink-0 shadow-sm bg-[#FFF8F0] dark:bg-[#1B2F52]`}
    />
  );

  if (!animateEntry || reduced) {
    return <span className={`inline-flex shrink-0 ${floatClass}`}>{content}</span>;
  }

  return (
    <motion.span
      key={`avatar-${childId}`}
      initial={{ opacity: 0, scale: 0.84, y: 4 }}
      animate={{ opacity: 1, scale: 1, y: 0 }}
      transition={{ ...SPRING_HERO, delay: childId === 'mateo' ? 0.1 : 0.04 }}
      className={`inline-flex shrink-0 ${floatClass}`}
    >
      {content}
    </motion.span>
  );
}
