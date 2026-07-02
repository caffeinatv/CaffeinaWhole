export interface VideoModel {
  id: string;
  bunny_video_id: string;
  playbackUrl: string;
  thumbnailUrl: string | null;
  caption: string | null;
  creator_name: string | null;
  creator_id: string | null;
  duration_seconds: number;
  like_count: number;
  comment_count: number;
  view_count: number;
  published_at: string | null;
  tags: string[];
  score?: number;
  // Local state
  isLiked: boolean;
  isSaved: boolean;
}

export interface CommentModel {
  id: string;
  video_id: string;
  user_id: string | null;
  session_id: string | null;
  display_name: string;
  content: string;
  created_at: string;
}

export interface MessageModel {
  id: string;
  title: string;
  body: string;
  type: string;
  created_at: string;
}

export interface TagModel {
  id: number;
  name: string;
  isFollowed: boolean;
}

export * from './types/messages';
