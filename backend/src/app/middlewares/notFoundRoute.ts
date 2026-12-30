import type { RequestHandler } from 'express';
import AppError from '../errors/AppError';

const notFoundRoute: RequestHandler = () => {
  throw new AppError(404, 'This address does not exist', 'ROUTE_NOT_FOUND');
};

export default notFoundRoute;
