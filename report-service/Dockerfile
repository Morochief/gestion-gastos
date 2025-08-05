# Use Ruby 3.2
FROM ruby:3.2-slim

# Install system dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    libpq-dev \
    curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy Gemfile and Gemfile.lock
COPY Gemfile Gemfile.lock ./

# Install gems
RUN bundle config set deployment 'true' && \
    bundle config set without 'development test' && \
    bundle install

# Copy application code
COPY . .

# Expose port
EXPOSE 8083

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:8083/health || exit 1

# Command to run
CMD ["bundle", "exec", "ruby", "app.rb", "-o", "0.0.0.0", "-p", "8083"]