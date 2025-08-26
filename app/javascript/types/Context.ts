export interface Context {
  id: number;
  title: string;
  contextType: ContextType;
  startDate: Date;
  endDate: Date;
  organisationId: number;
}

export interface CreateContextData {
  title: string;
  contextType: ContextType;
  startDate: Date;
  endDate: Date | null;
  organisationId: number;
}

export type ContextType = "project" | "event";
