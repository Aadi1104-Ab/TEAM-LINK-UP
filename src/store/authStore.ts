import { create } from 'zustand'
import { supabase } from '@/lib/supabase'
import type { User } from '@/types'
import type { Session, RealtimeChannel } from '@supabase/supabase-js'

interface AuthState {
  user: User | null
  session: Session | null
  isLoading: boolean
  setUser: (user: User | null) => void
  setSession: (session: Session | null) => void
  signOut: () => Promise<void>
  refreshUser: () => Promise<void>
}

export const useAuthStore = create<AuthState>((set) => ({
  user: null,
  session: null,
  isLoading: true,

  setUser: (user) => set({ user }),
  setSession: (session) => set({ session }),

  signOut: async () => {
    await supabase.auth.signOut()
    cleanupUserSubscription()
    set({ user: null, session: null })
  },

  refreshUser: async () => {
    const { data: { user: authUser } } = await supabase.auth.getUser()
    if (authUser) {
      const { data: userData } = await supabase
        .from('users')
        .select('*')
        .eq('id', authUser.id)
        .single()
      if (userData) {
        set({ user: userData })
      }
    }
  },
}))

let userChannel: RealtimeChannel | null = null

const cleanupUserSubscription = () => {
  if (userChannel) {
    supabase.removeChannel(userChannel)
    userChannel = null
  }
}

const subscribeToUserChanges = (userId: string) => {
  if (!userId) return

  cleanupUserSubscription()
  userChannel = supabase
    .channel(`user-profile-${userId}`)
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'users', filter: `id=eq.${userId}` },
      (payload) => {
        const next = payload.new as User | null
        if (next) {
          useAuthStore.setState({ user: next })
        }
      }
    )
    .subscribe()
}

const loadUserProfile = async (userId: string) => {
  try {
    const { data, error } = await supabase
      .from('users')
      .select('*')
      .eq('id', userId)
      .maybeSingle()

    if (error && error.code !== 'PGRST116') {
      console.error('Error fetching user profile:', error)
      return null
    }

    if (data) {
      return data
    }

    const { data: authData, error: authError } = await supabase.auth.getUser()
    if (authError) {
      console.error('Error getting auth user for profile bootstrap:', authError)
      return null
    }

    const authUser = authData.user
    if (!authUser?.email) {
      return null
    }

    const { data: insertedProfile, error: insertError } = await supabase
      .from('users')
      .upsert(
        {
          id: userId,
          email: authUser.email,
          name: authUser.user_metadata?.name || authUser.email.split('@')[0] || 'User',
        } as never,
        { onConflict: 'id' }
      )
      .select('*')
      .single()

    if (insertError) {
      console.error('Error bootstrapping missing user profile:', insertError)
      return null
    }

    return insertedProfile
  } catch (error) {
    console.error('Unexpected error fetching user profile:', error)
    return null
  }
}

// Initialize auth state
supabase.auth
  .getSession()
  .then(async ({ data: { session } }) => {
    useAuthStore.setState({ session })

    if (!session) {
      cleanupUserSubscription()
      useAuthStore.setState({ user: null, isLoading: false })
      return
    }

    subscribeToUserChanges(session.user.id)
    const user = await loadUserProfile(session.user.id)
    useAuthStore.setState({ user, isLoading: false })
  })
  .catch((error) => {
    console.error('Error getting auth session:', error)
    cleanupUserSubscription()
    useAuthStore.setState({ user: null, session: null, isLoading: false })
  })

// Listen to auth changes
supabase.auth.onAuthStateChange((_event, session) => {
  useAuthStore.setState({ session })

  if (!session) {
    cleanupUserSubscription()
    useAuthStore.setState({ user: null, isLoading: false })
    return
  }

  subscribeToUserChanges(session.user.id)
  loadUserProfile(session.user.id)
    .then((user) => {
      useAuthStore.setState({ user, isLoading: false })
    })
    .catch((error) => {
      console.error('Error handling auth state change:', error)
      useAuthStore.setState({ user: null, isLoading: false })
    })
})
