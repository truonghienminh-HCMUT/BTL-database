import { type DefaultOptions, type UseMutationOptions } from '@tanstack/react-query';

import { SqlApiError } from '../types/api';

export const queryConfig = {
  queries: {
    refetchOnWindowFocus: false,
    retry: (failureCount, error) => {
      if (error instanceof SqlApiError && error.status && (error.status === 400 || error.status === 422)) {
        return false;
      }
      return failureCount < 1;
    },
    staleTime: 1000 * 60,
  },
  mutations: {
    retry: false,
  },
} satisfies DefaultOptions;

export type ApiFnReturnType<FnType extends (...args: never[]) => Promise<unknown>> =
  Awaited<ReturnType<FnType>>;

export type QueryConfig<T extends (...args: never[]) => unknown> = Omit<
  ReturnType<T>,
  'queryKey' | 'queryFn'
>;

export type MutationConfig<
  MutationFnType extends (...args: never[]) => Promise<unknown>,
> = UseMutationOptions<
  ApiFnReturnType<MutationFnType>,
  SqlApiError,
  Parameters<MutationFnType>[0]
>;
