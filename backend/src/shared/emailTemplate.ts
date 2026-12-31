export type EmailJob =
  | { template: 'signup-code'; to: string; code: string }
  | { template: 'reset-code'; to: string; code: string }
  | { template: 'already-registered'; to: string }
  | { template: 'password-changed'; to: string }
  | { template: 'deletion-requested'; to: string; date: string }
  | { template: 'warning'; to: string; message: string };

const layout = (title: string, body: string) => `<!doctype html>
<html lang="en">
<body style="margin:0;padding:24px;background:#f8fafc;font-family:Arial,sans-serif;color:#1e293b">
  <div style="max-width:480px;margin:0 auto;padding:32px;background:#fff;border-radius:20px">
    <p style="margin:0 0 24px;font-size:20px;font-weight:bold;color:#ea580c">BarkSocial</p>
    <h1 style="margin:0 0 12px;font-size:20px;color:#020617">${title}</h1>
    ${body}
  </div>
</body>
</html>`;

const escapeHtml = (text: string) =>
  text.replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);

const paragraph = (text: string) =>
  `<p style="margin:0 0 12px;font-size:15px;line-height:1.5">${text}</p>`;

const codeBlock = (code: string) =>
  `<p style="margin:20px 0;padding:16px;background:#ffedd5;border-radius:12px;text-align:center;font-size:30px;font-weight:bold;letter-spacing:8px">${code}</p>`;

const codeEmail = (to: string, title: string, intro: string, code: string) => {
  const note =
    'It works for 10 minutes. Never share it. If you did not ask for it, you can ignore this email.';
  return {
    to,
    // Not in the subject: that shows on a locked phone.
    subject: title,
    text: `${intro}\n\n${code}\n\n${note}`,
    html: layout(title, paragraph(intro) + codeBlock(code) + paragraph(note)),
  };
};

const textEmail = (to: string, title: string, text: string) => ({
  to,
  subject: title,
  text,
  html: layout(title, paragraph(escapeHtml(text))),
});

export const renderEmail = (job: EmailJob) => {
  switch (job.template) {
    case 'signup-code':
      return codeEmail(
        job.to,
        'Your sign-up code',
        'Enter this code in the app:',
        job.code,
      );
    case 'reset-code':
      return codeEmail(
        job.to,
        'Your password reset code',
        'Enter this code in the app to choose a new password:',
        job.code,
      );
    case 'already-registered':
      return textEmail(
        job.to,
        'You already have an account',
        'Someone tried to sign up with this email, but it already has a BarkSocial account. Log in instead, or use "Forgot password". If it was not you, you can ignore this email.',
      );
    case 'deletion-requested':
      return textEmail(
        job.to,
        'Your account will be deleted',
        `Your BarkSocial account is hidden now and will be deleted after ${job.date}. Changed your mind, or was it not you? Log in before that day and choose "Keep my account".`,
      );
    case 'warning':
      return textEmail(
        job.to,
        'A warning about your account',
        `A BarkSocial moderator sent you this warning: ${job.message}`,
      );
    case 'password-changed':
      return textEmail(
        job.to,
        'Your password was changed',
        'The password of your BarkSocial account was just changed and every phone was logged out. If it was not you, use "Forgot password" in the app now.',
      );
  }
};
