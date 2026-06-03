export const FAMILY_FILE_FOLDERS = {
  DIARY: 'diary',
  DOCS: 'docs',
  RECEIPTS: 'receipts'
} as const;

export type FamilyFileFolder =
  (typeof FAMILY_FILE_FOLDERS)[keyof typeof FAMILY_FILE_FOLDERS];

export type FamilyFileRecord = {
  id: string;
  contentType: string;
  createdAt: string | null;
  createdByUserId: string;
  displayName: string;
  familyId: string;
  folder: FamilyFileFolder;
  size: number;
  storagePath: string;
};

export function familyFileFolderLabel(folder: FamilyFileFolder) {
  const labels: Record<FamilyFileFolder, string> = {
    [FAMILY_FILE_FOLDERS.DIARY]: 'Diario',
    [FAMILY_FILE_FOLDERS.DOCS]: 'Documentos',
    [FAMILY_FILE_FOLDERS.RECEIPTS]: 'Recibos'
  };

  return labels[folder];
}
