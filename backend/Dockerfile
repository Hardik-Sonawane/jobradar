FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o jobradar .

FROM alpine:latest
RUN apk --no-cache add ca-certificates tzdata
WORKDIR /root/
COPY --from=builder /app/jobradar .
COPY --from=builder /app/index.html .
COPY --from=builder /app/static ./static
EXPOSE 8080
CMD ["./jobradar"]
