import { MessageType } from "./Message";

export interface ConversationType {
  id: number;
  visibility: ConversationVisibility;
  context?: ConversationContext;
  crisisCell?: CnversationCrisisCell;
  lastMessage?: MessageType;
  user?: ConversationUser;
}

export interface CnversationCrisisCell {
  id: number;
  name: string;
}

export interface ConversationUser {
  id: number;
  name: string;
}

export interface ConversationContext {
  id: number;
  title: string;
}

export interface CreateConversationData {
  contextId: number;
  visibility: ConversationVisibility;
  crisisCellId: number | null;
}

export type ConversationVisibility = "public" | "private" | "crisis_cell";
