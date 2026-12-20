const errors: Record<string, string> = {
  credenciais: "Confira seu e-mail e sua senha.",
  "sem-acesso": "Esta conta não possui acesso administrativo.",
  "link-invalido": "Este link de autenticação é inválido ou expirou.",
  "senha-minima": "A senha precisa ter pelo menos oito caracteres.",
  cadastro: "Não foi possível criar a conta. Se você já tem cadastro, entre com suas credenciais.",
  "senha-invalida": "Não foi possível atualizar a senha. Solicite um novo link se necessário.",
};

const messages: Record<string, string> = {
  "confirme-email": "Confira sua caixa de e-mail para confirmar o cadastro.",
  recuperacao: "Se existir uma conta com esse e-mail, enviaremos as instruções de recuperação.",
  "senha-alterada": "Sua senha foi atualizada. Entre com as novas credenciais.",
};

export type AuthSearch = Promise<{ erro?: string; mensagem?: string; next?: string }>;

export function authMessages(params: { erro?: string; mensagem?: string }) {
  return { error: params.erro ? errors[params.erro] : undefined, message: params.mensagem ? messages[params.mensagem] : undefined };
}
