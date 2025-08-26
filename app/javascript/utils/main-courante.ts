import { format, isToday, isYesterday, formatDistanceToNow } from "date-fns";
import { fr } from "date-fns/locale";

import type { MessageType } from "../types";

interface GroupedMessages {
  label: string;
  messages: MessageType[];
}

export const formatVisibility = (
  visibility: string | undefined,
  crisisCellName: string | undefined
): string => {
  if (!visibility) return "";
  switch (visibility) {
    case "public":
      return "public";
    case "private":
      return "privé";
    case "crisis_cell":
      return `cellule de crise : ${crisisCellName}`;
    default:
      return "";
  }
};

export const formatDate = (timestamp: number, withDistance = false): string => {
  const date = new Date(timestamp);

  if (isToday(date) || isYesterday(date)) {
    if (withDistance) {
      return formatDistanceToNow(date, { addSuffix: true, locale: fr });
    } else {
      return format(date, "HH:mm", { locale: fr });
    }
  } else {
    return format(date, "dd/MM/yy", { locale: fr });
  }
};

export const groupMessagesByDate = (
  messages: MessageType[]
): GroupedMessages[] => {
  const sorted = [...messages].sort((a, b) => a.createdAt - b.createdAt);

  const groups: { [label: string]: MessageType[] } = {};

  sorted.forEach((message: MessageType) => {
    const date = new Date(message.createdAt);
    let label = "";

    if (isToday(date)) {
      label = "Aujourd’hui";
    } else if (isYesterday(date)) {
      label = "Hier";
    } else {
      label = format(date, "dd MMMM yyyy", { locale: fr });
    }

    if (!groups[label]) {
      groups[label] = [];
    }

    groups[label].push(message);
  });

  return Object.entries(groups)
    .sort((a, b) => {
      const dateA = new Date(a[1][0].createdAt);
      const dateB = new Date(b[1][0].createdAt);
      return dateA.getTime() - dateB.getTime();
    })
    .map(([label, messages]) => ({ label, messages }));
};
