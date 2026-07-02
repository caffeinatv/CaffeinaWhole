import { supabase } from '../supabase';
import { ConversationModel, DmModel } from '../types';

export class MessagingService {
  constructor(private currentUserId: string) {}

  /**
   * Get all conversations for the current user, with the other user's profile
   */
  async getConversations(): Promise<ConversationModel[]> {
    try {
      const { data, error } = await supabase
        .from('conversations')
        .select('*')
        .or(`user_one.eq.${this.currentUserId},user_two.eq.${this.currentUserId}`)
        .order('last_message_at', { ascending: false });

      if (error) {
        throw error;
      }

      const conversations: ConversationModel[] = [];

      for (const json of data || []) {
        const isUserOne = json.user_one === this.currentUserId;
        const otherUserId = isUserOne ? json.user_two : json.user_one;

        // Fetch profile for the other user
        let otherName = 'User';
        let otherAvatar = null;
        try {
          const { data: profile } = await supabase
            .from('profiles')
            .select('display_name, avatar_url')
            .eq('id', otherUserId)
            .maybeSingle();
            
          if (profile) {
            otherName = profile.display_name || 'User';
            otherAvatar = profile.avatar_url;
          }
        } catch {}

        conversations.push({
          id: json.id,
          otherUserId: otherUserId,
          otherUserName: otherName,
          otherAvatarUrl: otherAvatar,
          lastMessageText: json.last_message_text,
          lastMessageAt: json.last_message_at,
          createdAt: json.created_at,
        });
      }

      return conversations;
    } catch (e) {
      console.error('MessagingService: getConversations error:', e);
      return [];
    }
  }

  /**
   * Get or create a conversation with another user
   */
  async getOrCreateConversation(otherUserId: string): Promise<string | null> {
    // Ensure user_one is the smaller UUID
    const userOne = this.currentUserId < otherUserId ? this.currentUserId : otherUserId;
    const userTwo = this.currentUserId < otherUserId ? otherUserId : this.currentUserId;

    try {
      // Try to find existing
      const { data: existing } = await supabase
        .from('conversations')
        .select('id')
        .eq('user_one', userOne)
        .eq('user_two', userTwo)
        .maybeSingle();

      if (existing) return existing.id;

      // Create new
      const { data: created, error: createError } = await supabase
        .from('conversations')
        .insert({
          user_one: userOne,
          user_two: userTwo,
        })
        .select('id')
        .single();

      if (createError) throw createError;
      return created?.id || null;
    } catch (e) {
      console.error('MessagingService: getOrCreateConversation error:', e);
      return null;
    }
  }

  /**
   * Get messages for a conversation
   */
  async getMessages(conversationId: string): Promise<DmModel[]> {
    try {
      const { data, error } = await supabase
        .from('direct_messages')
        .select('*')
        .eq('conversation_id', conversationId)
        .order('created_at', { ascending: true })
        .limit(100);

      if (error) throw error;

      return (data || []).map((json: Record<string, unknown>) => ({
        id: json.id as string,
        conversationId: json.conversation_id as string,
        senderId: json.sender_id as string,
        content: json.content as string,
        createdAt: json.created_at as string,
        isMine: json.sender_id === this.currentUserId,
      }));
    } catch (e) {
      console.error('MessagingService: getMessages error:', e);
      return [];
    }
  }

  /**
   * Send a message
   */
  async sendMessage(conversationId: string, content: string): Promise<DmModel | null> {
    try {
      const { data, error } = await supabase
        .from('direct_messages')
        .insert({
          conversation_id: conversationId,
          sender_id: this.currentUserId,
          content: content,
        })
        .select()
        .single();

      if (error) throw error;

      // Update conversation's last message
      await supabase
        .from('conversations')
        .update({
          last_message_text: content,
          last_message_at: new Date().toISOString(),
        })
        .eq('id', conversationId);

      return {
        id: data.id,
        conversationId: data.conversation_id,
        senderId: data.sender_id,
        content: data.content,
        createdAt: data.created_at,
        isMine: data.sender_id === this.currentUserId,
      };
    } catch (e) {
      console.error('MessagingService: sendMessage error:', e);
      return null;
    }
  }

  /**
   * Search users by name for starting a new DM
   */
  async searchUsers(query: string): Promise<{ id: string; display_name: string; avatar_url?: string | null }[]> {
    if (!query.trim()) return [];
    try {
      const { data, error } = await supabase
        .from('profiles')
        .select('id, display_name, avatar_url')
        .ilike('display_name', `%${query}%`)
        .neq('id', this.currentUserId)
        .limit(20);

      if (error) throw error;

      return (data || []).map((row: Record<string, unknown>) => ({
        id: row.id as string,
        display_name: (row.display_name as string | null) || 'User',
        avatar_url: (row.avatar_url as string | null) ?? null,
      }));
    } catch (e) {
      console.error('MessagingService: searchUsers error:', e);
      return [];
    }
  }
}
