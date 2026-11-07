# ReadyBy: Order Ahead, Eat on Time

CS370 Web & Mobile Development project.

## Structure
- `client/` React + Tailwind CSS frontend
- `server/` Node.js + Express + MongoDB backend

## Run the server
```bash
cd server
npm install
cp .env.example .env   # then fill in your own values
npm run dev
```
Check it works: http://localhost:5000/api/health

## Run the client
```bash
cd client
npm install
npm run dev
```

## Team rules
- Never commit `.env` or passwords.
- Work on a branch (`feature/<name>`), open a pull request, and have one teammate review it before merging to `main`.
