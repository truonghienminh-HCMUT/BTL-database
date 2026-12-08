import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { BrowserRouter } from 'react-router-dom';

import { AppShell } from './components/layout/app-shell';
import { AuthProvider } from './features/auth/auth-context';
import { queryConfig } from './lib/react-query';

const queryClient = new QueryClient({
  defaultOptions: queryConfig,
});

export function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter>
        <AuthProvider>
          <AppShell />
        </AuthProvider>
      </BrowserRouter>
    </QueryClientProvider>
  );
}

export default App;
