# MetalERP — versão para equipe (Supabase + Vercel)

ERP web para metalúrgicas: do pedido do cliente à nota fiscal, com engenharia, produção, estoque por lotes, qualidade, rastreabilidade, financeiro e controle de acessos.

O sistema inteiro está num único `index.html`. Os dados ficam no **Supabase** e se atualizam em tempo real na tela de todos. O site é publicado de graça na **Vercel**.

## O que vem no projeto

```
├── index.html     # o sistema inteiro (configuração no bloco CONFIGURAÇÃO, perto do fim)
├── supabase.sql   # tabela, regras de segurança (RLS) e tempo real: rodar uma vez no Supabase
├── vercel.json    # cabeçalhos de segurança
├── README.md
└── LICENSE
```

## Como fica para a equipe

- Cada pessoa entra com **e-mail e senha** e confirma o e-mail pelo link que o Supabase envia.
- Quem cria conta fica **aguardando liberação**. Você define o perfil em **Configurações › Usuários e acessos**: vendas, PCP, qualidade, operador, financeiro e outros.
- As regras do banco protegem os dados no servidor:
  - quem não foi liberado não lê nem grava nada da empresa;
  - só administradores mudam acessos e perfis;
  - ninguém consegue se dar permissão sozinho;
  - cada gravação fica carimbada com quem gravou e quando.
- **Esqueci a senha** envia um link por e-mail para criar uma nova.

## Passo a passo (uns 15 minutos)

### 1. Criar o projeto no Supabase

1. Entre em [supabase.com](https://supabase.com) (pode usar a conta do GitHub) e clique em **New project**.
2. Dê o nome `metalerp`, crie uma senha para o banco (guarde-a) e escolha a região **South America (São Paulo)**.
3. Espere o projeto ficar pronto, cerca de 2 minutos.

### 2. Criar o banco

1. Abra o `supabase.sql` e, na função `metalerp_dono()`, troque `seu-email@exemplo.com` pelo **seu e-mail**, em minúsculas.
2. No Supabase, vá em **SQL Editor › New query**, cole o arquivo inteiro e clique em **Run**.
3. No fim deve aparecer `documentos | true`, que mostra que a tabela foi criada com a segurança ligada.

### 3. Pegar a URL e a chave

1. Em **Project Settings › API** (em projetos novos pode aparecer como **Data API** ou **API Keys**), copie:
   - **Project URL**, por exemplo `https://abcdefghijk.supabase.co`;
   - a chave **anon** / **publishable**.
2. No `index.html`, procure o bloco `CONFIGURAÇÃO` e preencha:

```js
window.METALERP = {
  supabase: {
    url: "https://abcdefghijk.supabase.co",
    anonKey: "eyJhbGciOi...",
  },
  donos: ["seu-email@exemplo.com"],
};
```

> A chave **anon** é pública: foi feita para ficar no site, e quem protege os dados são as regras do `supabase.sql`. **Nunca** coloque a chave `service_role` / `secret` no `index.html`.

### 4. Publicar no GitHub e na Vercel

1. Em [github.com/new](https://github.com/new), crie o repositório `metalerp`, clique em **uploading an existing file**, arraste os arquivos do projeto e clique em **Commit changes**.
2. Em [vercel.com](https://vercel.com), clique em **Add New… › Project**, importe o repositório, escolha o preset **Other** e clique em **Deploy**.
3. Anote o endereço do site, por exemplo `https://metalerp-xxxx.vercel.app`.

### 5. Informar o endereço ao Supabase

No Supabase, em **Authentication › URL Configuration**:

- **Site URL:** o endereço da Vercel.
- **Redirect URLs:** adicione o mesmo endereço e, se for testar no computador, `http://localhost:3000`.

Sem isso, os links de confirmação de e-mail e de "esqueci a senha" voltam para o endereço errado.

### 6. Primeiro acesso

1. Abra o site, clique em **Criar minha conta** com o seu e-mail de dono e confirme pelo link que chega por e-mail.
2. Entre. Você já é **Administrador**.
3. Opcional: clique em **Carregar dados de exemplo** para ver 5 meses de vendas, produção e financeiro fictícios.
4. Preencha **Configurações › Empresa**: razão social, CNPJ, UF e regime. Esses dados vão nos PDFs e nas notas.
5. Mande o endereço para a equipe. Cada pessoa cria a conta e aparece para você liberar.

## Perfis prontos

| Perfil | Edita | Só consulta |
|---|---|---|
| Administrador | tudo, incluindo usuários e perfis | — |
| Gerente industrial | todos os módulos | configurações |
| Comercial / vendas | vendas, fiscal | início, estoque, PCP, financeiro, engenharia, rastreabilidade |
| PCP / planejamento | PCP, chão de fábrica, engenharia | início, estoque, compras, qualidade, vendas, custos, rastreabilidade, manutenção |
| Operador de produção | chão de fábrica | PCP |
| Qualidade | qualidade | início, estoque, PCP, compras, engenharia, rastreabilidade |
| Almoxarifado | estoque, compras | início, qualidade, PCP, rastreabilidade |
| Financeiro | financeiro | início, fiscal, vendas, compras, custos |
| Somente consulta | — | tudo, menos configurações |

Os perfis podem ser ajustados, duplicados e criados em **Configurações › Perfis e permissões**.

A divisão por módulo, como "o operador não mexe no financeiro", é aplicada pelas telas. No banco, a regra é:

- quem não foi liberado não vê nada;
- quem foi liberado grava os dados da empresa;
- só administradores mexem em acessos e perfis.

## Bom saber

- **Plano gratuito do Supabase:** o projeto é pausado depois de alguns dias sem nenhum acesso. Para reativar, basta abrir o painel do Supabase e clicar em **Restore**. Com a equipe usando todo dia, isso não acontece. Confira os limites atuais em [supabase.com/pricing](https://supabase.com/pricing).
- **E-mails de confirmação:** o serviço de e-mail que vem com o Supabase tem limite baixo de envios por hora e é feito para testes. Para a equipe toda, configure um SMTP próprio em **Authentication › Emails › SMTP Settings**, por exemplo com o e-mail da empresa ou um serviço como Resend ou Brevo.
- **Backup:** o Supabase faz backups no plano pago. No gratuito, exporte de vez em quando em **Table Editor › documentos › Export to CSV**.
- **Nota fiscal sem valor fiscal:** a NF-e gerada serve para conferência e integração. Para valer, precisa ser assinada com o certificado digital A1 da empresa e autorizada pela SEFAZ, por um emissor oficial ou integrador. O DANFE sai marcado "SEM VALOR FISCAL".
- **Impostos simplificados:** confira alíquotas e NCMs com a contabilidade.
- **Testar sem Supabase:** com `url` e `anonKey` vazios, o sistema roda em modo local, com os dados guardados só no navegador.

## Mudar o código

O `index.html` tem tudo, em blocos comentados perto do fim do arquivo:

- `CONFIGURAÇÃO`;
- `plataforma` (login e banco do Supabase);
- `regras de negócio` (validações, consumo FIFO, NF-e, financeiro, perfis);
- `telas e interações`.

Depois de editar, faça commit no GitHub: a Vercel publica a nova versão sozinha.

## Tecnologias

- HTML, CSS e JavaScript puro, sem framework e sem build.
- [Supabase](https://supabase.com): Auth, Postgres com RLS e Realtime, pela biblioteca supabase-js 2.
- [jsPDF](https://github.com/parallax/jsPDF) e jsPDF-AutoTable para os PDFs, carregados sob demanda.
- Vercel para hospedagem estática.

## Licença

MIT.
