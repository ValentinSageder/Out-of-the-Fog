FROM python:3.11-slim

WORKDIR /app

COPY tools/lobby_directory_server.py /app/tools/lobby_directory_server.py
COPY Beta 1_3_3 Web /app/Beta 1_3_3 Web

ENV PORT=8787
ENV PUBLIC_WEB_HOST=0.0.0.0
ENV PUBLIC_WEB_ROOT=/app/Beta 1_3_3 Web

EXPOSE 8787

CMD ["python", "/app/tools/lobby_directory_server.py"]
