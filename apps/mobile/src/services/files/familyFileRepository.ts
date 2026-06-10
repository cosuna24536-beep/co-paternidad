import type { DocumentPickerAsset } from 'expo-document-picker';

import {
  FAMILY_FILE_FOLDERS,
  type FamilyFileFolder,
  type FamilyFileRecord
} from '../../domain/familyFiles';
import { apiRequest, subscribeWithPolling } from '../api/client';

const MAX_UPLOAD_SIZE_BYTES = 10 * 1024 * 1024;
const ALLOWED_CONTENT_TYPES = ['application/pdf'];

export type UploadFamilyFileInput = {
  asset: DocumentPickerAsset;
  createdByUserId: string;
  familyId: string;
  folder: FamilyFileFolder;
};

export type UploadedFamilyFile = FamilyFileRecord & {
  downloadUrl: string;
};

export async function uploadFamilyFile(input: UploadFamilyFileInput): Promise<UploadedFamilyFile> {
  const displayName = sanitizeDisplayName(input.asset.name);
  const contentType = normalizeContentType(input.asset.mimeType);
  const size = input.asset.size ?? 0;

  if (!isAllowedContentType(contentType)) {
    throw new Error('Solo se permiten imagenes o PDF.');
  }

  if (size > MAX_UPLOAD_SIZE_BYTES) {
    throw new Error('El archivo debe pesar menos de 10 MB.');
  }

  const formData = new FormData();
  formData.append('folder', input.folder);
  formData.append('file', {
    name: displayName,
    type: contentType,
    uri: input.asset.uri
  } as unknown as Blob);

  const result = await apiRequest<{ file: FamilyFileRecord }>(`/families/${input.familyId}/files`, {
    body: formData,
    method: 'POST'
  });

  return {
    ...result.file,
    downloadUrl: `/families/${input.familyId}/files/${result.file.id}/download`
  };
}

export function subscribeFamilyFiles(
  familyId: string,
  onChange: (files: FamilyFileRecord[]) => void,
  onError: (error: Error) => void,
  _maxItems = 8
) {
  return subscribeWithPolling(async () => {
    const result = await apiRequest<{ files: FamilyFileRecord[] }>(`/families/${familyId}/files`);
    onChange(result.files.map(mapFamilyFile));
  }, onError);
}

function isAllowedContentType(contentType: string) {
  return contentType.startsWith('image/') || ALLOWED_CONTENT_TYPES.includes(contentType);
}

function mapFamilyFile(file: FamilyFileRecord): FamilyFileRecord {
  return {
    ...file,
    folder: normalizeFolder(file.folder)
  };
}

function normalizeContentType(value: string | undefined) {
  return value?.trim() || 'application/octet-stream';
}

function normalizeFolder(value: unknown): FamilyFileFolder {
  return Object.values(FAMILY_FILE_FOLDERS).includes(value as FamilyFileFolder)
    ? value as FamilyFileFolder
    : FAMILY_FILE_FOLDERS.DOCS;
}

function sanitizeDisplayName(value: string) {
  const trimmed = value.trim();

  return trimmed || 'archivo-familiar';
}
