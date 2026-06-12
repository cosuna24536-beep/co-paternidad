import { useState } from 'react';
import {
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  TouchableOpacity,
  View,
} from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import { colors, typography, spacing, radius } from '../theme';

interface Message {
  id: string;
  from: 'mama' | 'papa' | 'system';
  text: string;
  time: string;
  neutralized?: boolean;
}

const DEMO_MESSAGES: Message[] = [
  {
    id: '1',
    from: 'mama',
    text: 'Confirmé la cita con la pediatra para el próximo martes a las 4:30 PM. ¿Puedes llevarla tú ese día?',
    time: '09:15',
  },
  {
    id: '2',
    from: 'papa',
    text: 'Tengo una reunión de trabajo importante a esa hora. Sugiero que busquemos una alternativa o si puedes cambiarlo para el miércoles a la misma hora.',
    time: '10:02',
    neutralized: true,
  },
  {
    id: '3',
    from: 'system',
    text: 'Sofía "Pediatra" añadido al calendario',
    time: '10:02',
  },
  {
    id: '4',
    from: 'mama',
    text: 'De acuerdo, llamaré para moverlo al miércoles. ¿Estarás disponible?',
    time: '10:14',
  },
];

export function ChatIAScreen() {
  const [inputText, setInputText] = useState('');
  const [showToneFilter, setShowToneFilter] = useState(true);

  return (
    <KeyboardAvoidingView
      style={styles.container}
      behavior={Platform.OS === 'ios' ? 'padding' : 'height'}
      keyboardVerticalOffset={88}
    >
      {showToneFilter && (
        <View style={styles.toneBanner}>
          <View style={styles.toneIconWrap}>
            <MaterialIcons name="shield" size={20} color={colors.primary} />
          </View>
          <View style={styles.toneTextBlock}>
            <Text style={styles.toneTitle}>Filtro de Tono Neutro</Text>
            <Text style={styles.toneDesc}>
              Para asegurar una comunicación constructiva, la IA revisa y suaviza los mensajes automáticamente, manteniendo el enfoque exclusivamente en el bienestar de los hijos.
            </Text>
          </View>
          <TouchableOpacity onPress={() => setShowToneFilter(false)} style={styles.toneClose}>
            <MaterialIcons name="close" size={16} color={colors.onSurfaceVariant} />
          </TouchableOpacity>
        </View>
      )}

      <TouchableOpacity style={styles.childSelector}>
        <Text style={styles.childSelectorText}>Conversación sobre Sofía</Text>
        <MaterialIcons name="keyboard-arrow-down" size={20} color={colors.primary} />
      </TouchableOpacity>

      <ScrollView
        style={styles.messages}
        contentContainerStyle={styles.messagesContent}
        showsVerticalScrollIndicator={false}
      >
        {DEMO_MESSAGES.map((msg) => {
          if (msg.from === 'system') {
            return (
              <View key={msg.id} style={styles.systemMsg}>
                <MaterialIcons name="event" size={14} color={colors.primary} />
                <Text style={styles.systemText}>{msg.text}</Text>
              </View>
            );
          }

          const isMama = msg.from === 'mama';
          return (
            <View key={msg.id} style={[styles.bubbleRow, isMama ? styles.bubbleRowLeft : styles.bubbleRowRight]}>
              <View style={[styles.bubble, isMama ? styles.bubbleLeft : styles.bubbleRight]}>
                <Text style={styles.bubbleSender}>{isMama ? 'Mamá' : 'Papá'}  {msg.time}</Text>
                <Text style={[styles.bubbleText, !isMama && styles.bubbleTextRight]}>{msg.text}</Text>
                {msg.neutralized && (
                  <View style={styles.neutralizedBadge}>
                    <View style={styles.neutralizedDot} />
                    <Text style={styles.neutralizedText}>Tono neutralizado por IA</Text>
                  </View>
                )}
              </View>
            </View>
          );
        })}
      </ScrollView>

      <View style={styles.inputBar}>
        <TextInput
          style={styles.input}
          placeholder="Escribe un mensaje..."
          placeholderTextColor={colors.outline}
          value={inputText}
          onChangeText={setInputText}
          multiline
        />
        <TouchableOpacity
          style={[styles.sendBtn, !inputText.trim() && styles.sendBtnDisabled]}
          disabled={!inputText.trim()}
        >
          <MaterialIcons name="rate-review" size={16} color="#ffffff" />
          <Text style={styles.sendBtnText}>Revisar y Enviar</Text>
        </TouchableOpacity>
      </View>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  toneBanner: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    backgroundColor: colors.surfaceContainerLow,
    marginHorizontal: spacing.lg,
    marginTop: spacing.md,
    borderRadius: 24,
    padding: spacing.md,
    gap: spacing.sm,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  toneIconWrap: {
    marginTop: 2,
  },
  toneTextBlock: {
    flex: 1,
  },
  toneTitle: {
    ...typography.labelMd,
    color: colors.primary,
    marginBottom: 4,
  },
  toneDesc: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
    lineHeight: 18,
  },
  toneClose: {
    padding: 2,
  },
  childSelector: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: spacing.md,
    gap: 4,
    borderTopWidth: 1,
    borderBottomWidth: 1,
    borderColor: colors.outlineVariant,
    backgroundColor: colors.surfaceContainerLow,
  },
  childSelectorText: {
    ...typography.bodyBold,
    color: colors.primary,
  },
  messages: {
    flex: 1,
  },
  messagesContent: {
    padding: spacing.lg,
    gap: spacing.md,
  },
  systemMsg: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 6,
    backgroundColor: colors.surfaceContainerLow,
    alignSelf: 'center',
    paddingHorizontal: spacing.md,
    paddingVertical: 6,
    borderRadius: radius.full,
  },
  systemText: {
    ...typography.caption,
    color: colors.primary,
  },
  bubbleRow: {
    maxWidth: '80%',
  },
  bubbleRowLeft: {
    alignSelf: 'flex-start',
  },
  bubbleRowRight: {
    alignSelf: 'flex-end',
  },
  bubble: {
    borderRadius: 24,
    padding: spacing.lg,
  },
  bubbleLeft: {
    backgroundColor: '#ffffff',
    borderTopLeftRadius: 4,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.06,
    shadowRadius: 4,
    elevation: 1,
  },
  bubbleRight: {
    backgroundColor: colors.primary,
    borderTopRightRadius: 4,
  },
  bubbleSender: {
    ...typography.caption,
    color: colors.outline,
    marginBottom: 4,
  },
  bubbleText: {
    ...typography.bodyBase,
    fontSize: 17,
    lineHeight: 26,
    color: colors.onBackground,
  },
  bubbleTextRight: {
    color: '#ffffff',
  },
  neutralizedBadge: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    marginTop: 8,
    backgroundColor: '#e8f0fe',
    borderRadius: radius.full,
    paddingHorizontal: spacing.sm,
    paddingVertical: 4,
    alignSelf: 'flex-start',
  },
  neutralizedDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: colors.primary,
  },
  neutralizedText: {
    ...typography.caption,
    color: colors.primary,
  },
  inputBar: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    gap: spacing.sm,
    padding: spacing.lg,
    borderTopWidth: 1,
    borderTopColor: colors.outlineVariant,
    backgroundColor: '#ffffff',
  },
  input: {
    flex: 1,
    ...typography.bodyBase,
    fontSize: 16,
    color: colors.onBackground,
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: 22,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
    maxHeight: 96,
  },
  sendBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: colors.primary,
    borderRadius: 22,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
    gap: 6,
    height: 48,
  },
  sendBtnDisabled: {
    backgroundColor: colors.outlineVariant,
  },
  sendBtnText: {
    ...typography.labelSm,
    color: '#ffffff',
  },
});
