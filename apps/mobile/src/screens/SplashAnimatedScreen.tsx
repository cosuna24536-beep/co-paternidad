import { useEffect, useRef } from 'react';
import { Animated, StyleSheet, Text, View } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import { colors, typography, radius } from '../theme';

interface Props {
  onFinish: () => void;
}

export function SplashAnimatedScreen({ onFinish }: Props) {
  const cardAnim = useRef(new Animated.Value(0)).current;
  const strikeAnim = useRef(new Animated.Value(0)).current;
  const normalAnim = useRef(new Animated.Value(0)).current;
  const progressAnim = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    Animated.sequence([
      Animated.parallel([
        Animated.spring(cardAnim, {
          toValue: 1,
          damping: 14,
          stiffness: 90,
          useNativeDriver: true,
        }),
      ]),
      Animated.delay(300),
      Animated.timing(strikeAnim, { toValue: 1, duration: 350, useNativeDriver: true }),
      Animated.delay(450),
      Animated.parallel([
        Animated.timing(strikeAnim, { toValue: 0, duration: 300, useNativeDriver: true }),
        Animated.timing(normalAnim, { toValue: 1, duration: 300, useNativeDriver: true }),
      ]),
      Animated.delay(200),
      Animated.timing(progressAnim, { toValue: 1, duration: 1100, useNativeDriver: false }),
    ]).start(() => onFinish());
  }, []);

  const cardStyle = {
    opacity: cardAnim,
    transform: [
      { scale: cardAnim.interpolate({ inputRange: [0, 1], outputRange: [0.72, 1] }) },
      { translateY: cardAnim.interpolate({ inputRange: [0, 1], outputRange: [24, 0] }) },
    ],
  };

  const progressWidth = progressAnim.interpolate({
    inputRange: [0, 1],
    outputRange: ['0%', '100%'],
  });

  return (
    <View style={styles.container}>
      <Animated.View style={[styles.logoCard, cardStyle]}>
        <View style={styles.iconWrap}>
          <MaterialIcons name="favorite" size={48} color="#e8709a" />
          <MaterialIcons name="person" size={22} color="#4287d6" style={styles.personIcon} />
        </View>
        <Text style={styles.cardLabel}>CoParenting</Text>
      </Animated.View>

      <View style={styles.titleBlock}>
        <Animated.Text style={[styles.titleStrike, { opacity: strikeAnim }]}>
          CoParenting
        </Animated.Text>
        <Animated.Text style={[styles.titleNormal, styles.titleOverlay, { opacity: normalAnim }]}>
          CoParenting
        </Animated.Text>
      </View>

      <Text style={styles.subtitle}>Claridad sin Conflicto</Text>

      <View style={styles.progressTrack}>
        <Animated.View style={[styles.progressBar, { width: progressWidth }]} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
    alignItems: 'center',
    justifyContent: 'center',
  },
  logoCard: {
    width: 148,
    height: 148,
    backgroundColor: '#ffffff',
    borderRadius: radius.lg,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 24,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.09,
    shadowRadius: 16,
    elevation: 5,
  },
  iconWrap: {
    width: 56,
    height: 56,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 6,
  },
  personIcon: {
    position: 'absolute',
    top: 14,
  },
  cardLabel: {
    ...typography.labelMd,
    color: colors.primary,
  },
  titleBlock: {
    height: 40,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 8,
  },
  titleStrike: {
    ...typography.displayLg,
    color: colors.onBackground,
    textDecorationLine: 'line-through',
  },
  titleNormal: {
    ...typography.displayLg,
    color: colors.onBackground,
  },
  titleOverlay: {
    position: 'absolute',
  },
  subtitle: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
    marginBottom: 28,
  },
  progressTrack: {
    width: 200,
    height: 3,
    backgroundColor: colors.outlineVariant,
    borderRadius: 999,
    overflow: 'hidden',
  },
  progressBar: {
    height: '100%',
    backgroundColor: colors.primary,
    borderRadius: 999,
  },
});
