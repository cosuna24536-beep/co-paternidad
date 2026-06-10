import { useRef, useState } from 'react';
import { Animated, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import { colors, typography, spacing, radius } from '../theme';

interface Props {
  onFinish: () => void;
}

const SLIDES = [
  {
    icon: 'favorite' as const,
    iconColor: '#e8709a',
    bgColor: '#fff0f5',
    title: 'Bienvenido a\nCoParenting MX',
    desc: 'Crianza compartida con claridad y sin conflictos.',
    showLogo: true,
  },
  {
    icon: 'event' as const,
    iconColor: colors.primary,
    bgColor: '#e8f0fe',
    title: 'Organización\nTotal',
    desc: 'Sincroniza eventos, clases y citas médicas de tus hijos en un solo lugar. Ambos estarán siempre informados.',
    showLogo: false,
  },
  {
    icon: 'account-balance-wallet' as const,
    iconColor: '#1a7f5a',
    bgColor: '#e6f4ef',
    title: 'Gastos\nTransparentes',
    desc: 'Registra gastos y consulta el balance de forma discreta. Sin sorpresas, solo cuentas claras por el bienestar de tus hijos.',
    showLogo: false,
  },
  {
    icon: 'psychology' as const,
    iconColor: '#7c5cbf',
    bgColor: '#f0ebfa',
    title: 'Mediación\nInteligente',
    desc: 'Nuestro asistente IA te ayuda a negociar cambios de horario con empatía, automatizando los ajustes en el calendario.',
    showLogo: false,
  },
];

export function OnboardingScreen({ onFinish }: Props) {
  const [index, setIndex] = useState(0);
  const fadeAnim = useRef(new Animated.Value(1)).current;

  const slide = SLIDES[index];
  const isLast = index === SLIDES.length - 1;

  function goNext() {
    if (isLast) {
      onFinish();
      return;
    }
    Animated.timing(fadeAnim, { toValue: 0, duration: 180, useNativeDriver: true }).start(() => {
      setIndex(index + 1);
      Animated.timing(fadeAnim, { toValue: 1, duration: 220, useNativeDriver: true }).start();
    });
  }

  return (
    <View style={styles.container}>
      {index > 0 && (
        <TouchableOpacity style={styles.skipBtn} onPress={onFinish}>
          <Text style={styles.skipText}>Saltar</Text>
        </TouchableOpacity>
      )}

      <Animated.View style={[styles.content, { opacity: fadeAnim }]}>
        <View style={[styles.illustration, { backgroundColor: slide.bgColor }]}>
          {slide.showLogo ? (
            <View style={styles.logoCard}>
              <View style={styles.logoIconWrap}>
                <MaterialIcons name="favorite" size={44} color="#e8709a" />
                <MaterialIcons name="person" size={20} color="#4287d6" style={styles.personIconSmall} />
              </View>
              <Text style={styles.logoText}>CoParenting</Text>
            </View>
          ) : (
            <View style={[styles.iconCircle, { backgroundColor: slide.bgColor }]}>
              <MaterialIcons name={slide.icon} size={72} color={slide.iconColor} />
            </View>
          )}
        </View>

        <Text style={styles.title}>{slide.title}</Text>
        <Text style={styles.desc}>{slide.desc}</Text>
      </Animated.View>

      <View style={styles.footer}>
        <View style={styles.dots}>
          {SLIDES.map((_, i) => (
            <View key={i} style={[styles.dot, i === index && styles.dotActive]} />
          ))}
        </View>

        <TouchableOpacity style={styles.nextBtn} onPress={goNext} activeOpacity={0.85}>
          <Text style={styles.nextBtnText}>{isLast ? 'Comenzar' : 'Siguiente'}</Text>
          <MaterialIcons name="arrow-forward" size={18} color="#ffffff" style={{ marginLeft: 6 }} />
        </TouchableOpacity>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  skipBtn: {
    position: 'absolute',
    top: 56,
    right: spacing.xl,
    zIndex: 10,
    paddingVertical: spacing.sm,
    paddingHorizontal: spacing.md,
  },
  skipText: {
    ...typography.labelMd,
    color: colors.onSurfaceVariant,
  },
  content: {
    flex: 1,
    alignItems: 'center',
    paddingTop: 60,
    paddingHorizontal: spacing.xl,
  },
  illustration: {
    width: '100%',
    height: 256,
    borderRadius: radius.lg,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: spacing.section,
  },
  logoCard: {
    width: 128,
    height: 128,
    backgroundColor: '#ffffff',
    borderRadius: radius.lg,
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.08,
    shadowRadius: 12,
    elevation: 4,
  },
  logoIconWrap: {
    width: 52,
    height: 52,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 4,
  },
  personIconSmall: {
    position: 'absolute',
    top: 14,
  },
  logoText: {
    ...typography.labelMd,
    color: colors.primary,
  },
  iconCircle: {
    width: 140,
    height: 140,
    borderRadius: 70,
    alignItems: 'center',
    justifyContent: 'center',
  },
  title: {
    ...typography.headlineH1,
    fontSize: 26,
    color: colors.onBackground,
    textAlign: 'center',
    marginBottom: spacing.md,
  },
  desc: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
    textAlign: 'center',
    lineHeight: 24,
    paddingHorizontal: 8,
  },
  footer: {
    paddingHorizontal: spacing.xl,
    paddingBottom: 48,
  },
  dots: {
    flexDirection: 'row',
    justifyContent: 'center',
    marginBottom: spacing.xl,
    gap: 8,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: colors.outlineVariant,
  },
  dotActive: {
    backgroundColor: colors.primary,
    width: 24,
  },
  nextBtn: {
    backgroundColor: colors.primary,
    borderRadius: radius.full,
    height: 52,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
  },
  nextBtnText: {
    ...typography.bodyBold,
    color: '#ffffff',
  },
});
