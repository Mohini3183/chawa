import { GoogleAuth } from 'google-auth-library';

export async function getGoogleAccessToken(
  clientEmail: string,
  privateKey: string,
  scopes: string[]
): Promise<string> {
  const auth = new GoogleAuth({
    credentials: {
      client_email: clientEmail,
      private_key: privateKey.replace(/\\n/g, '\n'),
    },
    scopes,
  });
  
  const client = await auth.getClient();
  const token = await client.getAccessToken();
  return token.token as string;
}
