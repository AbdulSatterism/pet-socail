import { OAuth2Client } from 'google-auth-library';
import config from '@/config';
import AppError from '../../errors/AppError';

export type GoogleIdentity = {
  googleId: string;
  email: string;
  emailVerified: boolean;
  name?: string;
};

const client = new OAuth2Client();

/** Checks an ID token with Google's keys. An object, so tests can replace `verify`. */
export const GoogleLogin = {
  async verify(idToken: string): Promise<GoogleIdentity> {
    if (!config.google_client_ids.length) {
      throw new AppError(503, 'Google login is not set up', 'GOOGLE_LOGIN_OFF');
    }
    try {
      const ticket = await client.verifyIdToken({
        idToken,
        audience: config.google_client_ids,
      });
      const claims = ticket.getPayload();
      if (!claims?.sub || !claims.email) throw new Error('missing claims');
      return {
        googleId: claims.sub,
        email: claims.email.toLowerCase(),
        emailVerified: claims.email_verified === true,
        name: claims.name,
      };
    } catch {
      throw new AppError(
        401,
        'Google did not accept this login',
        'GOOGLE_TOKEN_INVALID',
      );
    }
  },
};
