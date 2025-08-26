export interface MessageType {
  id: number;
  content: string;
  user?: MessageUser;
  createdAt: number;
}

interface MessageUser {
  id: number;
  name: string;
}

export interface CreateMessageData {
  content: string;
}
