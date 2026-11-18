import os
from supabase import create_client, Client

# Asegúrate de tener estas variables en tu archivo .env o en las Environment Variables de Render
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_KEY") # Usa tu service_role key o anon key según tus políticas

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)