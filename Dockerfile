FROM python:3.12-slim
WORKDIR /srv
COPY index.html .
USER 10001:10001
EXPOSE 8000
CMD ["python", "-m", "http.server", "8000"]
