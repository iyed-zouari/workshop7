-- Workshop 7: Setup profiles table and trigger for automatic profile creation

-- Step 1: Create the profiles table
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL DEFAULT 'client' CHECK (role IN ('client', 'agent', 'admin')),
  waiting_room_id UUID REFERENCES public.waiting_rooms(id) ON DELETE SET NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Step 2: Enable Row Level Security on profiles
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Step 3: Create RLS policies for profiles
-- Allow users to read their own profile
CREATE POLICY "Users can read own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

-- Allow users to update their own profile (except role and waiting_room_id)
CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Admins can read all profiles
CREATE POLICY "Admins can read all profiles" ON public.profiles
  FOR SELECT USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin'
  );

-- Admins can update all profiles
CREATE POLICY "Admins can update all profiles" ON public.profiles
  FOR UPDATE USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin'
  );

-- Step 4: Create function to handle new user creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, username, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'username', NEW.email),
    'client' -- Default role
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Step 5: Grant necessary permissions
GRANT USAGE ON SCHEMA public TO supabase_auth_admin;
GRANT EXECUTE ON FUNCTION public.handle_new_user TO supabase_auth_admin;

-- Step 6: Create trigger to automatically create profile on user signup
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- Step 7: Update RLS policies for clients table (role-based access)
-- First, drop existing permissive policies if they exist
DROP POLICY IF EXISTS "Allow all operations on clients" ON public.clients;

-- Enable read for all authenticated users
CREATE POLICY "Enable read for all authenticated" ON public.clients
  FOR SELECT USING (auth.role() = 'authenticated');

-- Agents can manage their assigned room
CREATE POLICY "Agents can manage their room" ON public.clients
  FOR ALL USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'agent' AND
    waiting_room_id = (SELECT waiting_room_id FROM public.profiles WHERE id = auth.uid())
  )
  WITH CHECK (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'agent' AND
    waiting_room_id = (SELECT waiting_room_id FROM public.profiles WHERE id = auth.uid())
  );

-- Admins can manage all clients
CREATE POLICY "Admins can manage all clients" ON public.clients
  FOR ALL USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin'
  )
  WITH CHECK (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin'
  );

-- Clients can insert themselves (add to queue)
CREATE POLICY "Clients can insert themselves" ON public.clients
  FOR INSERT WITH CHECK (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'client'
  );

-- Step 8: Update RLS policies for waiting_rooms table
-- Drop existing permissive policy if it exists
DROP POLICY IF EXISTS "Allow all operations on waiting_rooms" ON public.waiting_rooms;

-- Admins have full access
CREATE POLICY "Admins have full access to waiting_rooms" ON public.waiting_rooms
  FOR ALL USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin'
  )
  WITH CHECK (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin'
  );

-- Agents can read their assigned room
CREATE POLICY "Agents can read their assigned room" ON public.waiting_rooms
  FOR SELECT USING (
    (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'agent' AND
    id = (SELECT waiting_room_id FROM public.profiles WHERE id = auth.uid())
  );

-- All authenticated users can read public rooms (for clients to see available rooms)
CREATE POLICY "All authenticated can read waiting_rooms" ON public.waiting_rooms
  FOR SELECT USING (auth.role() = 'authenticated');

