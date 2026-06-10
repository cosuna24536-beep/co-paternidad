import { useEffect, useMemo, useState } from 'react';
import {
  ActivityIndicator,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import * as DocumentPicker from 'expo-document-picker';
import { MaterialIcons } from '@expo/vector-icons';
import { getApiSetupState } from '../config/api';
import { useActiveFamily } from '../hooks/useActiveFamily';
import { useFamilySubscription } from '../hooks/useFamilySubscription';
import {
  subscribeToAuthState,
  type AppUser,
} from '../services/auth/emailAuth';
import {
  subscribeFamilyFiles,
  uploadFamilyFile,
} from '../services/files/familyFileRepository';
import {
  FAMILY_FILE_FOLDERS,
  familyFileFolderLabel,
  type FamilyFileFolder,
  type FamilyFileRecord,
} from '../domain/familyFiles';
import { subscribeChildProfiles } from '../services/family/familyRepository';
import type { ChildProfile } from '../domain/family';
import { FAMILY_ROLES } from '../domain/family';
import { subscribeFamilyMembers } from '../services/family/familyRepository';
import type { FamilyMember, FamilyRole } from '../domain/family';
import { colors, spacing, radius, typography } from '../theme';

function formatFileSize(size: number) {
  if (size >= 1024 * 1024) return `${(size / (1024 * 1024)).toFixed(1)} MB`;
  return `${Math.max(1, Math.round(size / 1024))} KB`;
}

function folderIcon(folder: FamilyFileFolder): 'receipt' | 'description' | 'photo' | 'folder' {
  if (folder === FAMILY_FILE_FOLDERS.RECEIPTS) return 'receipt';
  if (folder === FAMILY_FILE_FOLDERS.DOCS) return 'description';
  if (folder === FAMILY_FILE_FOLDERS.DIARY) return 'photo';
  return 'folder';
}

function folderColor(folder: FamilyFileFolder) {
  if (folder === FAMILY_FILE_FOLDERS.RECEIPTS) return colors.categoryEducation;
  if (folder === FAMILY_FILE_FOLDERS.DOCS) return colors.surfaceContainerLow;
  if (folder === FAMILY_FILE_FOLDERS.DIARY) return colors.categoryClothing;
  return colors.surfaceContainerLow;
}

export function DocumentosScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const [user, setUser] = useState<AppUser | null>(null);
  const [familyFiles, setFamilyFiles] = useState<FamilyFileRecord[]>([]);
  const [familyMembers, setFamilyMembers] = useState<FamilyMember[]>([]);
  const [isUploading, setIsUploading] = useState(false);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [activeFolder, setActiveFolder] = useState<FamilyFileFolder | 'all'>('all');

  const { activeFamilyId } = useActiveFamily({
    apiConfigured: apiState.configured,
    userId: user?.uid ?? null,
  });

  const { hasEssentialAccess } = useFamilySubscription({
    familyId: activeFamilyId,
    apiConfigured: apiState.configured,
  });

  const currentMember = familyMembers.find((m) => m.userId === user?.uid);
  const canManage = currentMember
    ? ([FAMILY_ROLES.PAYER, FAMILY_ROLES.CO_PARENT, FAMILY_ROLES.GUARDIAN] as FamilyRole[]).includes(currentMember.role)
    : false;

  useEffect(() => {
    if (!apiState.configured) return;
    return subscribeToAuthState(setUser);
  }, [apiState.configured]);

  useEffect(() => {
    if (!activeFamilyId || !apiState.configured) {
      setFamilyFiles([]);
      setFamilyMembers([]);
      return;
    }
    const unsub1 = subscribeFamilyFiles(activeFamilyId, setFamilyFiles, () => {});
    const unsub2 = subscribeFamilyMembers(activeFamilyId, setFamilyMembers, () => {});
    return () => { unsub1(); unsub2(); };
  }, [activeFamilyId, apiState.configured]);

  const filteredFiles = useMemo(() => {
    if (activeFolder === 'all') return familyFiles;
    return familyFiles.filter((f) => f.folder === activeFolder);
  }, [familyFiles, activeFolder]);

  const folders: Array<FamilyFileFolder | 'all'> = [
    'all',
    FAMILY_FILE_FOLDERS.RECEIPTS,
    FAMILY_FILE_FOLDERS.DOCS,
    FAMILY_FILE_FOLDERS.DIARY,
  ];

  function folderLabel(folder: FamilyFileFolder | 'all') {
    if (folder === 'all') return 'Todos';
    return familyFileFolderLabel(folder);
  }

  async function handleUpload(folder: FamilyFileFolder) {
    if (!user || !activeFamilyId || !canManage || !hasEssentialAccess) {
      setStatusMessage('Se requiere sesión, familia, rol y acceso Esencial.');
      return;
    }
    try {
      const result = await DocumentPicker.getDocumentAsync({
        copyToCacheDirectory: true,
        multiple: false,
        type: folder === FAMILY_FILE_FOLDERS.DIARY ? 'image/*' : ['image/*', 'application/pdf'],
      });
      if (result.canceled || result.assets.length === 0) return;
      setIsUploading(true);
      setStatusMessage('Subiendo archivo...');
      const uploaded = await uploadFamilyFile({
        asset: result.assets[0],
        createdByUserId: user.uid,
        familyId: activeFamilyId,
        folder,
      });
      setStatusMessage(`Archivo subido: ${uploaded.displayName}`);
    } catch (e) {
      setStatusMessage(e instanceof Error ? e.message : 'Error al subir archivo.');
    } finally {
      setIsUploading(false);
    }
  }

  return (
    <View style={styles.screen}>
      <ScrollView contentContainerStyle={styles.content}>
        {/* Upload buttons */}
        {activeFamilyId && hasEssentialAccess && canManage && (
          <View style={styles.uploadRow}>
            {[FAMILY_FILE_FOLDERS.RECEIPTS, FAMILY_FILE_FOLDERS.DOCS, FAMILY_FILE_FOLDERS.DIARY].map(
              (folder) => (
                <TouchableOpacity
                  key={folder}
                  style={styles.uploadBtn}
                  onPress={() => handleUpload(folder)}
                  disabled={isUploading}
                >
                  <MaterialIcons name={folderIcon(folder)} size={20} color={colors.primary} />
                  <Text style={styles.uploadBtnText}>{familyFileFolderLabel(folder)}</Text>
                </TouchableOpacity>
              )
            )}
          </View>
        )}

        {/* Access warnings */}
        {!activeFamilyId && (
          <View style={styles.warningCard}>
            <MaterialIcons name="info-outline" size={20} color={colors.statusPending} />
            <Text style={styles.warningText}>
              Ve a la pestaña Familia para unirte o crear una familia.
            </Text>
          </View>
        )}

        {activeFamilyId && !hasEssentialAccess && (
          <View style={styles.warningCard}>
            <MaterialIcons name="lock-outline" size={20} color={colors.statusPending} />
            <Text style={styles.warningText}>
              Activa tu suscripción Esencial para subir y ver archivos.
            </Text>
          </View>
        )}

        {statusMessage && (
          <View style={styles.messageCard}>
            <Text style={styles.messageText}>{statusMessage}</Text>
          </View>
        )}

        {/* Folder filter tabs */}
        {activeFamilyId && (
          <ScrollView horizontal showsHorizontalScrollIndicator={false}>
            <View style={styles.filterRow}>
              {folders.map((folder) => (
                <TouchableOpacity
                  key={folder}
                  style={[
                    styles.filterChip,
                    activeFolder === folder && styles.filterChipActive,
                  ]}
                  onPress={() => setActiveFolder(folder)}
                >
                  <Text
                    style={[
                      styles.filterChipText,
                      activeFolder === folder && styles.filterChipTextActive,
                    ]}
                  >
                    {folderLabel(folder)}
                  </Text>
                </TouchableOpacity>
              ))}
            </View>
          </ScrollView>
        )}

        {/* Files grid */}
        {isUploading ? (
          <ActivityIndicator color={colors.primary} style={{ marginTop: spacing.xl }} />
        ) : filteredFiles.length === 0 ? (
          <View style={styles.emptyCard}>
            <MaterialIcons name="folder-open" size={48} color={colors.outline} />
            <Text style={styles.emptyTitle}>Sin archivos</Text>
            <Text style={styles.emptySubtitle}>
              {activeFamilyId && hasEssentialAccess && canManage
                ? 'Usa los botones de arriba para subir recibos, documentos o fotos.'
                : 'Los archivos familiares aparecerán aquí.'}
            </Text>
          </View>
        ) : (
          <View style={styles.filesList}>
            {filteredFiles.map((file) => (
              <View key={file.id} style={styles.fileCard}>
                <View style={[styles.fileIconWrap, { backgroundColor: folderColor(file.folder) }]}>
                  <MaterialIcons
                    name={folderIcon(file.folder)}
                    size={24}
                    color={colors.primary}
                  />
                </View>
                <View style={styles.fileBody}>
                  <Text style={styles.fileName} numberOfLines={1}>
                    {file.displayName}
                  </Text>
                  <Text style={styles.fileMeta}>
                    {familyFileFolderLabel(file.folder)} · {formatFileSize(file.size)}
                  </Text>
                  <Text style={styles.fileType} numberOfLines={1}>
                    {file.contentType}
                  </Text>
                </View>
              </View>
            ))}
          </View>
        )}
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    padding: spacing.xl,
    paddingBottom: 40,
    gap: spacing.lg,
  },
  uploadRow: {
    flexDirection: 'row',
    gap: spacing.md,
  },
  uploadBtn: {
    flex: 1,
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: radius.md,
    padding: spacing.md,
    alignItems: 'center',
    gap: spacing.xs,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    borderStyle: 'dashed',
  },
  uploadBtnText: {
    ...typography.caption,
    color: colors.primary,
    fontFamily: 'Inter_600SemiBold',
    textAlign: 'center',
  },
  warningCard: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.sm,
    backgroundColor: '#fff7ed',
    borderRadius: radius.md,
    padding: spacing.lg,
    borderWidth: 1,
    borderColor: '#fed7aa',
  },
  warningText: {
    ...typography.labelSm,
    color: colors.statusPending,
    flex: 1,
  },
  messageCard: {
    backgroundColor: '#fefce8',
    borderRadius: radius.md,
    padding: spacing.md,
    borderWidth: 1,
    borderColor: '#fde68a',
  },
  messageText: {
    ...typography.labelSm,
    color: '#92400e',
  },
  filterRow: {
    flexDirection: 'row',
    gap: spacing.sm,
    paddingRight: spacing.xl,
  },
  filterChip: {
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.sm,
    borderRadius: radius.full,
    backgroundColor: colors.surfaceContainerLow,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  filterChipActive: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  filterChipText: {
    ...typography.labelSm,
    color: colors.onSurfaceVariant,
  },
  filterChipTextActive: {
    color: colors.onPrimary,
  },
  emptyCard: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.md,
    padding: spacing.xxl,
    alignItems: 'center',
    gap: spacing.md,
    marginTop: spacing.xl,
  },
  emptyTitle: {
    ...typography.headlineH2,
    color: colors.onBackground,
  },
  emptySubtitle: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
    textAlign: 'center',
  },
  filesList: {
    gap: spacing.md,
  },
  fileCard: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: radius.md,
    padding: spacing.lg,
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  fileIconWrap: {
    width: 48,
    height: 48,
    borderRadius: radius.md,
    alignItems: 'center',
    justifyContent: 'center',
  },
  fileBody: {
    flex: 1,
    gap: 2,
  },
  fileName: {
    ...typography.labelMd,
    color: colors.onBackground,
  },
  fileMeta: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  fileType: {
    ...typography.caption,
    color: colors.outline,
  },
});
