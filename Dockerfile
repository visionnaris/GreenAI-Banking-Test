FROM mcr.microsoft.com/playwright:v1.61.1-focal

WORKDIR /app

# Install Python and pip
RUN apt-get update && apt-get install -y python3 python3-pip && rm -rf /var/lib/apt/lists/*

# Copy package files
COPY package*.json ./
COPY requirements.txt ./

# Install Node dependencies
RUN npm ci

# Install Python dependencies
RUN pip install -r requirements.txt

# Install Playwright browsers
RUN npx playwright install

# Copy the rest of your project
COPY . .

# Default command to run both TS and Python tests
CMD ["npm", "test"]
