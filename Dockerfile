FROM mcr.microsoft.com/playwright:v1.61.1-focal

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci

# Install Playwright browsers
RUN npx playwright install

# Copy the rest of your project
COPY . .

# Default command to run tests
CMD ["npm", "test"]
