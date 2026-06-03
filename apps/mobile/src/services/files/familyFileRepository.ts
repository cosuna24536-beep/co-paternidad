import type { DocumentPickerAsset } from 'expo-document-picker';
import {
  collection,
  doc,
  limit,
  onSnapshot,
  orderBy,
  query,
  type QueryDocumentSnapshot
} from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';
import { getDownloadURL, ref, uploadBytes } from 'firebase/storage';

import {
  FAMILY_FILE_FOLDERS,
  type FamilyFileFolder,
  type FamilyFileRecord
} from '../../domain/familyFiles';
import { FirebaseNotConfiguredError } from '../firebase/errors';
import { getFirebaseServices } from '../firebase/client';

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

type RegisterFamilyFileInput = {
  contentType: string;
  displayName: string;
  familyId: string;
  fileId: string;
  folder: FamilyFileFolder;
  size: number;
  storagePath: string;
};

type RegisterFamilyFileResult = {
  contentType: string;
  displayName: string;
  fileId: string;
  folder: FamilyFileFolder;
  size: number;
  storagePath: string;
};

export async function uploadFamilyFile(input: UploadFamilyFileInput): Promise<UploadedFamilyFile> {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  const displayName = sanitizeDisplayName(input.asset.name);
  const contentType = normalizeContentType(input.asset.mimeType);
  const size = input.asset.size ?? 0;

  if (!isAllowedContentType(contentType)) {
    throw new Error('Solo se permiten imagenes o PDF.');
  }

  if (size > MAX_UPLOAD_SIZE_BYTES) {
    throw new Error('El archivo debe pesar menos de 10 MB.');
  }

  const fileDocRef = doc(collection(services.db, 'families', input.familyId, 'files'));
  const storagePath = buildStoragePath(input.familyId, input.folder, fileDocRef.id, displayName);
  const storageRef = ref(services.storage, storagePath);
  const blob = await assetToBlob(input.asset);

  await uploadBytes(storageRef, blob, {
    contentType,
    customMetadata: {
      originalName: displayName,
      uploadedByUserId: input.createdByUserId
    }
  });

  const registerFile = httpsCallable<RegisterFamilyFileInput, RegisterFamilyFileResult>(
    services.functions,
    'registerFamilyFile'
  );
  const registered = await registerFile({
    contentType,
    displayName,
    familyId: input.familyId,
    fileId: fileDocRef.id,
    folder: input.folder,
    size,
    storagePath
  });
  const downloadUrl = await getDownloadURL(storageRef);

  return {
    contentType: registered.data.contentType,
    createdAt: null,
    createdByUserId: input.createdByUserId,
    displayName: registered.data.displayName,
    downloadUrl,
    familyId: input.familyId,
    folder: registered.data.folder,
    id: registered.data.fileId,
    size: registered.data.size,
    storagePath: registered.data.storagePath
  };
}

export function subscribeFamilyFiles(
  familyId: string,
  onChange: (files: FamilyFileRecord[]) => void,
  onError: (error: Error) => void,
  maxItems = 8
) {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  const filesQuery = query(
    collection(services.db, 'families', familyId, 'files'),
    orderBy('createdAt', 'desc'),
    limit(maxItems)
  );

  return onSnapshot(
    filesQuery,
    (snapshot) => {
      onChange(snapshot.docs.map((docSnapshot) => mapFamilyFile(familyId, docSnapshot)));
    },
    onError
  );
}

async function assetToBlob(asset: DocumentPickerAsset) {
  if (asset.file) {
    return asset.file;
  }

  const response = await fetch(asset.uri);

  return response.blob();
}

function buildStoragePath(
  familyId: string,
  folder: FamilyFileFolder,
  documentId: string,
  displayName: string
) {
  return `families/${familyId}/${folder}/${documentId}-${sanitizePathSegment(displayName)}`;
}

function isAllowedContentType(contentType: string) {
  return contentType.startsWith('image/') || ALLOWED_CONTENT_TYPES.includes(contentType);
}

function mapFamilyFile(
  familyId: string,
  docSnapshot: QueryDocumentSnapshot
): FamilyFileRecord {
  const data = docSnapshot.data();
  const folder = normalizeFolder(data.folder);

  return {
    contentType: stringValue(data.contentType, 'application/octet-stream'),
    createdAt: timestampToIso(data.createdAt),
    createdByUserId: stringValue(data.createdByUserId, ''),
    displayName: stringValue(data.displayName, 'Archivo familiar'),
    familyId,
    folder,
    id: docSnapshot.id,
    size: numberValue(data.size),
    storagePath: stringValue(data.storagePath, '')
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

function sanitizePathSegment(value: string) {
  return sanitizeDisplayName(value)
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-zA-Z0-9._-]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 80) || 'archivo';
}

function stringValue(value: unknown, fallback: string) {
  return typeof value === 'string' && value.trim() ? value : fallback;
}

function numberValue(value: unknown) {
  return typeof value === 'number' && Number.isFinite(value) ? value : 0;
}

function timestampToIso(value: unknown) {
  if (!value) {
    return null;
  }

  if (typeof value === 'object' && 'toDate' in value && typeof value.toDate === 'function') {
    return value.toDate().toISOString();
  }

  return null;
}
