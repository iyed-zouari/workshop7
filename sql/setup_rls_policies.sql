-- Workshop 7: Row Level Security (RLS) Policies
-- This file contains the RLS policies for clients and waiting_rooms tables
-- Run this after creating the profiles table and trigger

-- ============================================
-- CLIENTS TABLE POLICIES
-- ============================================

-- Drop existing permissive policies if they exist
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

-- ============================================
-- WAITING_ROOMS TABLE POLICIES
-- ============================================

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

