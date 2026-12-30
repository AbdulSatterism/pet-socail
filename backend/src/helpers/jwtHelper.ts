import jwt, { type JwtPayload, type Secret, type SignOptions } from 'jsonwebtoken';

const createToken = (payload: object, secret: Secret, expireTime: string) =>
  jwt.sign(payload, secret, {
    algorithm: 'HS256',
    expiresIn: expireTime as SignOptions['expiresIn'],
  });

const verifyToken = (token: string, secret: Secret) =>
  jwt.verify(token, secret, { algorithms: ['HS256'] }) as JwtPayload;

export const jwtHelper = { createToken, verifyToken };
