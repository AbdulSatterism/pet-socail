import nodemailer from 'nodemailer';
import config from '../config';
import type { ISendEmail } from '../types/email';

const transporter = nodemailer.createTransport({
  host: config.email.host,
  port: config.email.port,
  secure: config.email.port === 465,
  // Mailpit has no login, so auth is only sent when it is set.
  auth: config.email.user
    ? { user: config.email.user, pass: config.email.pass }
    : undefined,
});

/** Throws on failure, so a queued job can retry it. */
const sendEmail = async (values: ISendEmail) => {
  await transporter.sendMail({ from: config.email.from, ...values });
};

export const emailHelper = { sendEmail };
