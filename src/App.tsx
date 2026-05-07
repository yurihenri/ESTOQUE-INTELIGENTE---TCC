
import { useEffect } from "react";
import { Toaster } from "@/components/ui/sonner";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { BrowserRouter, Routes, Route, useLocation } from "react-router-dom";
import { AuthProvider } from "@/contexts/AuthContext";
import ProtectedRoute from "@/components/auth/ProtectedRoute";
import Index from "./pages/Index";
import Login from "./pages/Login";
import Register from "./pages/Register";
import Dashboard from "./pages/Dashboard";
import Produtos from "./pages/Produtos";
import Categorias from "./pages/Categorias";
import Relatorios from "./pages/Relatorios";
import Alertas from "./pages/Alertas";
import IntegracaoDados from "./pages/IntegracaoDados";
import Configuracoes from "./pages/Configuracoes";
import Planos from "./pages/Planos";
import NotFound from "./pages/NotFound";

const queryClient = new QueryClient();

// 🔥 Componente que atualiza o título dinamicamente
function TitleUpdater() {
  const location = useLocation();

  useEffect(() => {
    const titles: Record<string, string> = {
      "/": "Hoppe - Início",
      "/login": "Hoppe - Login",
      "/register": "Hoppe - Cadastro",
      "/dashboard": "Hoppe - Dashboard",
      "/produtos": "Hoppe - Produtos",
      "/categorias": "Hoppe - Categorias",
      "/relatorios": "Hoppe - Relatórios",
      "/alertas": "Hoppe - Alertas",
      "/integracao-dados": "Hoppe - Integração de Dados",
      "/configuracoes": "Hoppe - Configurações",
      "/planos": "Hoppe - Planos",
    };

    document.title = titles[location.pathname] || "Hoppe - Página não encontrada";
  }, [location]);

  return null;
}

function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <AuthProvider>
        <Toaster />
        <BrowserRouter>
          {/* Atualiza o título da aba */}
          <TitleUpdater />

          <Routes>
            <Route path="/" element={<Index />} />
            <Route path="/login" element={<Login />} />
            <Route path="/register" element={<Register />} />

            <Route path="/dashboard" element={
              <ProtectedRoute>
                <Dashboard />
              </ProtectedRoute>
            } />

            <Route path="/produtos" element={
              <ProtectedRoute>
                <Produtos />
              </ProtectedRoute>
            } />

            <Route path="/categorias" element={
              <ProtectedRoute>
                <Categorias />
              </ProtectedRoute>
            } />

            <Route path="/relatorios" element={
              <ProtectedRoute>
                <Relatorios />
              </ProtectedRoute>
            } />

            <Route path="/alertas" element={
              <ProtectedRoute>
                <Alertas />
              </ProtectedRoute>
            } />

            <Route path="/integracao-dados" element={
              <ProtectedRoute>
                <IntegracaoDados />
              </ProtectedRoute>
            } />

            <Route path="/configuracoes" element={
              <ProtectedRoute>
                <Configuracoes />
              </ProtectedRoute>
            } />

            <Route path="/planos" element={
              <ProtectedRoute>
                <Planos />
              </ProtectedRoute>
            } />

            <Route path="*" element={<NotFound />} />
          </Routes>
        </BrowserRouter>
      </AuthProvider>
    </QueryClientProvider>
  );
}

export default App;
