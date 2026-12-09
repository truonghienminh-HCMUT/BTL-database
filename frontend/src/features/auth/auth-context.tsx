import { useQueryClient } from '@tanstack/react-query';
import * as React from 'react';
import { useNavigate } from 'react-router-dom';

import {
  clearCsrfToken,
  registerUnauthorizedHandler,
  setCsrfToken,
} from '../../lib/api-client';
import type { DangNhapPayload, HoSo } from '../../types/auth.types';
import { getMe, loginApi, logoutApi } from './api/auth-api';

interface AuthContextValue {
  user: HoSo | null;
  isLoading: boolean;
  isCustomer: boolean;
  isAdmin: boolean;
  login: (payload: DangNhapPayload) => Promise<HoSo>;
  logout: () => Promise<void>;
  refreshUser: () => Promise<HoSo | null>;
  setUser: React.Dispatch<React.SetStateAction<HoSo | null>>;
}

const AuthContext = React.createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = React.useState<HoSo | null>(null);
  const [isLoading, setIsLoading] = React.useState(true);
  const queryClient = useQueryClient();
  const navigate = useNavigate();

  const refreshUser = React.useCallback(async (): Promise<HoSo | null> => {
    try {
      const profile = await getMe();
      setUser(profile);
      return profile;
    } catch {
      setUser(null);
      return null;
    }
  }, []);

  React.useEffect(() => {
    let active = true;
    getMe()
      .then((profile) => {
        if (active) setUser(profile);
      })
      .catch(() => {
        if (active) setUser(null);
      })
      .finally(() => {
        if (active) setIsLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  React.useEffect(() => {
    registerUnauthorizedHandler((currentPath) => {
      setUser(null);
      clearCsrfToken();
      queryClient.clear();
      navigate(`/login?redirect=${encodeURIComponent(currentPath)}`, {
        replace: true,
        state: { sessionExpired: true },
      });
    });
    return () => {
      registerUnauthorizedHandler(null);
    };
  }, [navigate, queryClient]);

  const login = React.useCallback(
    async (payload: DangNhapPayload): Promise<HoSo> => {
      const res = await loginApi(payload);
      setCsrfToken(res.CsrfToken);
      setUser(res.NguoiDung);
      queryClient.invalidateQueries();
      return res.NguoiDung;
    },
    [queryClient],
  );

  const logout = React.useCallback(async () => {
    try {
      await logoutApi();
    } finally {
      setUser(null);
      clearCsrfToken();
      queryClient.clear();
    }
  }, [queryClient]);

  const isCustomer = Boolean(user?.VaiTro.includes('KhachHang'));
  const isAdmin = Boolean(user?.VaiTro.includes('QuanTriVien'));

  const value = React.useMemo<AuthContextValue>(
    () => ({
      user,
      isLoading,
      isCustomer,
      isAdmin,
      login,
      logout,
      refreshUser,
      setUser,
    }),
    [user, isLoading, isCustomer, isAdmin, login, logout, refreshUser],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = React.useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth phải được dùng bên trong AuthProvider.');
  }
  return ctx;
}
