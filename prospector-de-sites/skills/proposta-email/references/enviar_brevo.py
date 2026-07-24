#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Script para enviar e-mail via SMTP do Brevo (Sendinblue)
Lê as configurações do prospector-config.json na mesma diretoria.
Uso: python enviar_brevo.py --to "destinatario@email.com" --subject "Assunto" --body "Corpo do email"
"""

import json
import os
import smtplib
import ssl
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
import argparse

def load_config():
    """Carrega o arquivo prospector-config.json do diretório atual."""
    config_path = os.path.join(os.path.dirname(__file__), '..', '..', 'prospector-config.json')
    # Se não encontrar, tenta no diretório atual
    if not os.path.exists(config_path):
        config_path = 'prospector-config.json'
    try:
        with open(config_path, 'r', encoding='utf-8') as f:
            return json.load(f)
    except FileNotFoundError:
        print(f"ERRO: Arquivo {config_path} não encontrado. Certifique-se de que o prospector-config.json existe.")
        exit(1)
    except json.JSONDecodeError as e:
        print(f"ERRO: Falha ao analisar o JSON em {config_path}: {e}")
        exit(1)

def send_brevo_email(to_email, subject, body_html, config):
    """Envia e-mail usando as configurações do Brevo do config."""
    brevo_config = config.get('envio', {}).get('brevoSMTP', {})

    host = brevo_config.get('host', 'smtp.brevo.com')
    port = brevo_config.get('port', 587)
    user = brevo_config.get('user')
    password = brevo_config.get('pass')
    from_email = brevo_config.get('from_email')
    from_name = brevo_config.get('from_name', 'Remetente')

    if not all([user, password, from_email]):
        print("ERRO: Configurações do Brevo incompletas no prospector-config.json.")
        print("Verifique se envio.brevoSMTP contém user, pass e from_email.")
        exit(1)

    # Cria a mensagem
    msg = MIMEMultipart('alternative')
    msg['Subject'] = subject
    msg['From'] = f"{from_name} <{from_email}>"
    msg['To'] = to_email

    # Parte HTML
    part = MIMEText(body_html, 'html')
    msg.attach(part)

    # Conecta e envia
    context = ssl.create_default_context()
    try:
        with smtplib.SMTP(host, port) as server:
            server.starttls(context=context)
            server.login(user, password)
            text = msg.as_string()
            server.sendmail(from_email, to_email, text)
        print(f"E-mail enviado com sucesso para {to_email}")
        return True
    except Exception as e:
        print(f"ERRO ao enviar e-mail: {e}")
        return False

def main():
    parser = argparse.ArgumentParser(description='Enviar e-mail via SMTP do Brevo')
    parser.add_argument('--to', required=True, help='Destinatário do e-mail')
    parser.add_argument('--subject', required=True, help='Assunto do e-mail')
    parser.add_argument('--body', required=True, help='Corpo do e-mail (HTML)')
    args = parser.parse_args()

    config = load_config()
    success = send_brevo_email(args.to, args.subject, args.body, config)
    exit(0 if success else 1)

if __name__ == '__main__':
    main()