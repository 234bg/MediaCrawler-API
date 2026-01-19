# Stage 1: Build the Application
FROM python:3.11-slim AS build

# Set the working directory inside the container
WORKDIR /usr/src/app

# Install system dependencies needed for building Python packages
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Create a virtual environment
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Copy requirements.txt if it exists
COPY requirements.tx[t] ./requirements.txt

# Install Python dependencies only if requirements.txt exists
RUN pip install --upgrade pip && \
    if [ -f requirements.txt ]; then \
        pip install -r requirements.txt; \
    fi

# Copy the rest of the application source code
COPY . .

# Stage 2: Create the Final Production Image
FROM python:3.11-slim

# Set the working directory
WORKDIR /usr/src/app

# Install only runtime dependencies if needed
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy the virtual environment from the build stage
COPY --from=build /opt/venv /opt/venv

# Copy the application code
COPY --from=build /usr/src/app .

# Set the virtual environment as the active Python environment
ENV PATH="/opt/venv/bin:$PATH"

# Create a non-root user to run the application
RUN useradd -m -u 1000 appuser && chown -R appuser:appuser /usr/src/app
USER appuser

# 关键修改1：添加必要的环境变量
ENV PYTHONUNBUFFERED=1
ENV TZ=Asia/Shanghai

# 关键修改2：修正暴露端口
EXPOSE 8000

# 关键修改3：修正启动命令（最重要！）
# 原错误：CMD ["python", "app.py"]
# 正确应为：CMD ["uvicorn", "api.main:app", "--host", "0.0.0.0", "--port", "8000"]
CMD ["uvicorn", "api.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "1"]