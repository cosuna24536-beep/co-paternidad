export type ChildId = 'sofia' | 'mateo';
export type ChildFilter = 'todos' | ChildId;
export type ParentRole = 'mama' | 'papa';

export type ScreenId =
  | 'inicio'
  | 'calendario'
  | 'gastos'
  | 'ia'
  | 'mensajes'
  | 'salud'
  | 'escuela'
  | 'documentos'
  | 'tareas'
  | 'diario'
  | 'reportes';

export interface ChildProfile {
  id: ChildId;
  name: string;
  age: number;
  grade: string;
  school: string;
  avatar: string;
  emoji: string;
  accentBg: string;
  accentText: string;
}

export interface ChecklistItem {
  id: string;
  label: string;
  child: ChildFilter;
  checked: boolean;
}

export interface AgendaItem {
  id: string;
  time: string;
  title: string;
  detail: string;
  emoji: string;
  child: ChildFilter;
  done: boolean;
}

export interface CustodyExchange {
  id: string;
  day: number; // Day of November 2026
  dateLabel: string;
  time: string;
  location: string;
  summary: string;
  fromParent: ParentRole;
  toParent: ParentRole;
  itemsToBring: string[];
  notes?: string;
}

export type ExpenseCategory =
  | 'Colegiatura'
  | 'Útiles'
  | 'Doctor'
  | 'Ropa'
  | 'Actividades'
  | 'Otros';

export type ExpenseStatus = 'pendiente' | 'liquidado' | 'rechazado';

export interface Expense {
  id: string;
  concept: string;
  category: ExpenseCategory;
  amountMxn: number;
  dateLabel: string;
  paidBy: ParentRole;
  child: ChildFilter;
  hasReceipt: boolean;
  receiptNote?: string;
  receiptImageUrl?: string;
  status: ExpenseStatus;
  rejectionReason?: string;
  confirmedAt?: string;
}

export interface SettlementRecord {
  id: string;
  dateLabel: string;
  amountMxn: number;
  method: string;
  itemsCount: number;
  isPartial?: boolean;
  remainingMxn?: number;
  payerLabel?: string;
  receiverLabel?: string;
}

export interface CustodyChangeProposal {
  exchangeId: string;
  originalTime: string;
  proposedTime: string;
  originalLocation: string;
  proposedLocation: string;
  reason: string;
  status: 'pendiente' | 'confirmado';
}

export interface ChatMessage {
  id: string;
  sender: ParentRole;
  text: string;
  time: string;
  dateGroup?: string;
}

export interface AiChatMessage {
  id: string;
  role: 'assistant' | 'user';
  text: string;
  time?: string;
  dateGroup?: string;
  suggestedDraft?: string;
}

export interface VaccineItem {
  id: string;
  name: string;
  dose: string;
  date: string;
  status: 'Aplicada' | 'Próxima';
}

export interface MedicalAppointment {
  id: string;
  title: string;
  doctor: string;
  date: string;
  time: string;
  location: string;
}

export interface ChildHealthRecord {
  childId: ChildId;
  weightKg: string;
  heightCm: string;
  bloodType: string;
  lastCheckup: string;
  pediatrician: {
    name: string;
    clinic: string;
    phone: string;
  };
  allergies: string[];
  notes: string;
  vaccines: VaccineItem[];
  appointments: MedicalAppointment[];
}

export interface HomeworkItem {
  id: string;
  subject: string;
  title: string;
  dueDate: string;
  done: boolean;
}

export interface GradeItem {
  subject: string;
  score: number;
  remark: string;
}

export interface SchoolNotice {
  id: string;
  title: string;
  date: string;
  detail: string;
  emoji: string;
}

export interface ChildSchoolRecord {
  childId: ChildId;
  schoolName: string;
  grade: string;
  teacher: string;
  scheduleSummary: string;
  weeklyHighlights: { day: string; activity: string; emoji: string }[];
  homework: HomeworkItem[];
  grades: GradeItem[];
  notices: SchoolNotice[];
}

export interface FamilyDocument {
  id: string;
  title: string;
  category: string;
  child: ChildFilter;
  status: 'Guardado';
  updatedAt: string;
  folio: string;
  emoji: string;
  summary: string;
}

export interface TaskItem {
  id: string;
  title: string;
  category: 'Hogar' | 'Escuela' | 'Intercambio' | 'Salud';
  child: ChildFilter;
  dueLabel: string;
  done: boolean;
  emoji: string;
}

export interface DiaryEntry {
  id: string;
  childId: ChildId;
  title: string;
  dateLabel: string;
  author: string;
  story: string;
  emoji: string;
  image?: string;
  isCelebration?: boolean;
  likes: number;
  likedByMe?: boolean;
}
