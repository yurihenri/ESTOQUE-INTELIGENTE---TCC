import React, { useState } from "react";

const Header: React.FC<{ title?: string }> = ({ title }) => {
  const [open, setOpen] = useState(false);

  // mock simples para mostrar o dropdown sem depender do hook externo
  const mockAlerts = [
    { id: 1, message: "Amoxicilina 500mg vencido há 2 dias", type: "critico" },
    { id: 2, message: "Clonazepam vence em 20 dias", type: "aviso" },
  ];

  return (
    <header className="flex items-center justify-between p-4 border-b border-gray-200">
      <h1 className="text-2xl font-semibold text-gray-900">{title ?? "Sistema"}</h1>

      <div className="relative">
        <button
          onClick={() => setOpen(!open)}
          aria-label="Notificações"
          className="relative p-2 rounded hover:bg-gray-100"
        >
          <span className="absolute -top-1 -right-1 bg-red-500 text-white text-xs rounded-full px-1">
            {mockAlerts.length}
          </span>

          {/* ícone de sino simples em SVG — sem dependências externas */}
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
            <path d="M18 8a6 6 0 10-12 0c0 7-3 9-3 9h18s-3-2-3-9" />
            <path d="M13.73 21a2 2 0 01-3.46 0" />
          </svg>
        </button>

        {open && (
          <div className="absolute right-0 mt-2 w-72 bg-white shadow-lg rounded border p-3 z-50">
            <h4 className="font-semibold mb-2">Notificações</h4>
            <ul className="space-y-2">
              {mockAlerts.map((a) => (
                <li
                  key={a.id}
                  className={`p-2 rounded ${
                    a.type === "critico" ? "bg-red-100 text-red-700" : "bg-yellow-100 text-yellow-700"
                  }`}
                >
                  {a.message}
                </li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </header>
  );
};

export default Header;