// Package milestone implements Milestone: on-chain freelance escrow on Gno.land.
//
// A client funds a job up front (in ugnot, sent with the CreateJob call) and
// splits the work into milestones. Each milestone is released to the
// freelancer only when the client approves it. If the two sides disagree, a
// designated arbiter (named at job creation) resolves the dispute, sending
// the milestone amount either to the freelancer or back to the client.
//
// Flow:
//  1. Client: CreateJob(freelancer, arbiter, title, descs, amounts) with
//     -send <sum of amounts>ugnot. One job, N milestones.
//  2. Freelancer does the work off-chain and tells the client.
//  3. Client: ApproveMilestone(jobID, idx) -> amount moves to freelancer.
//  4. Disagreement: OpenDispute(jobID, idx) (client or freelancer), then the
//     arbiter calls ResolveDispute(jobID, idx, release) — release=true pays
//     the freelancer, release=false refunds the client.
//  5. Client: CancelJob(jobID) refunds the whole escrow, but only while no
//     milestone has been released, refunded, or disputed.
//
// Security notes (see gno/docs/resources/effective-gno.md and
// gno/AGENTS.md — Gno Security Semantics):
//   - CreateJob pairs unsafe.OriginSend() with cur.Previous().IsUserCall().
//     OriginSend() alone is NOT proof of receipt: an intermediate code realm
//     or a `maketx run` ephemeral realm can attach -send and spend the
//     envelope elsewhere. IsUserCall() is true only for a pure EOA caller,
//     where the sent coins are guaranteed to have landed at this realm.
//   - All other mutations authorize against cur.Previous().Address(), the
//     immediate caller of the crossing function.
//   - Balances are read with banker.GetCoin(realm, denom) (single key), never
//     GetCoins() on a caller-supplied address (denom-count griefing).
//   - Render() sanitizes user-supplied titles/descriptions with
//     sanitize.InlineText before embedding them in markdown.
//
// Denomination: the realm escrows ugnot, the native testnet coin used by
// `gnokey maketx call -send`. The Gnome Tavern prizes are paid in GNOT
// tokens; escrow in ugnot is the hackathon-demo denomination, stated
// honestly in the submission README — it is NOT a GNOT-denominated escrow.
package milestone

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"
	"strconv"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/p/nt/ufmt/v0"
)

// Milestone statuses.
const (
	MilestonePending  = 0
	MilestoneReleased = 1
	MilestoneRefunded = 2
	MilestoneDisputed = 3
)

// Milestone is one funded step of a job. Amount is in ugnot.
type Milestone struct {
	Description string
	Amount      int64
	Status      int
}

// Job is one escrowed freelance engagement.
type Job struct {
	Client     address
	Freelancer address
	Arbiter    address
	Title      string
	Total      int64 // sum of milestone amounts, in ugnot
	Released   int64 // ugnot already paid out to the freelancer
	Cancelled  bool
	Milestones []Milestone
}

var (
	jobs    avl.Tree // job id (string) -> *Job
	counter int
)

func require(check bool, msg string) {
	if !check {
		panic(msg)
	}
}

func mustGet(jobID int) *Job {
	v := jobs.Get(strconv.Itoa(jobID))
	require(v != nil, "job not found")
	job, ok := v.(*Job)
	require(ok, "job not found")
	return job
}

func pay(cur realm, to address, amount int64) {
	banker_ := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	banker_.SendCoins(cur.Address(), to, chain.Coins{chain.NewCoin("ugnot", amount)})
}

// CreateJob opens a new escrowed job. The caller is the client and must send
// exactly the sum of the milestone amounts in ugnot with the call
// (gnokey maketx call -send <total>ugnot).
func CreateJob(cur realm, freelancer address, arbiter address, title string, descs []string, amounts []int64) int {
	// Payment check + receipt check must stay paired (see package doc).
	require(cur.Previous().IsUserCall(), "only user-call (maketx call) accepted")
	client := cur.Previous().Address()

	require(freelancer != "", "freelancer address required")
	require(arbiter != "", "arbiter address required")
	require(freelancer != client, "freelancer must differ from client")
	require(arbiter != client && arbiter != freelancer, "arbiter must be a third party")
	require(len(descs) > 0, "at least one milestone required")
	require(len(descs) == len(amounts), "descriptions and amounts must match")

	var total int64
	milestones := make([]Milestone, len(descs))
	for i := range descs {
		require(amounts[i] > 0, "milestone amount must be positive")
		require(descs[i] != "", "milestone description required")
		total += amounts[i]
		milestones[i] = Milestone{Description: descs[i], Amount: amounts[i], Status: MilestonePending}
	}

	sent := unsafe.OriginSend()
	require(sent.AmountOf("ugnot") == total, "sent ugnot must equal the sum of milestone amounts")

	counter++
	id := counter
	jobs.Set(strconv.Itoa(id), &Job{
		Client:     client,
		Freelancer: freelancer,
		Arbiter:    arbiter,
		Title:      title,
		Total:      total,
		Released:   0,
		Cancelled:  false,
		Milestones: milestones,
	})
	return id
}

// ApproveMilestone releases one milestone's amount to the freelancer.
// Only the client can approve.
func ApproveMilestone(cur realm, jobID int, idx int) {
	job := mustGet(jobID)
	require(cur.Previous().Address() == job.Client, "only the client can approve a milestone")
	require(!job.Cancelled, "job cancelled")
	require(idx >= 0 && idx < len(job.Milestones), "milestone index out of range")
	m := &job.Milestones[idx]
	require(m.Status == MilestonePending, "milestone is not pending")

	m.Status = MilestoneReleased
	job.Released += m.Amount
	jobs.Set(strconv.Itoa(jobID), job)
	pay(cross(cur), job.Freelancer, m.Amount)
}

// OpenDispute marks a pending milestone as disputed. Client or freelancer.
func OpenDispute(cur realm, jobID int, idx int) {
	job := mustGet(jobID)
	caller := cur.Previous().Address()
	require(caller == job.Client || caller == job.Freelancer, "only client or freelancer can open a dispute")
	require(!job.Cancelled, "job cancelled")
	require(idx >= 0 && idx < len(job.Milestones), "milestone index out of range")
	m := &job.Milestones[idx]
	require(m.Status == MilestonePending, "milestone is not pending")

	m.Status = MilestoneDisputed
	jobs.Set(strconv.Itoa(jobID), job)
}

// ResolveDispute settles a disputed milestone. Only the arbiter named at job
// creation. release=true pays the freelancer, release=false refunds the client.
func ResolveDispute(cur realm, jobID int, idx int, release bool) {
	job := mustGet(jobID)
	require(cur.Previous().Address() == job.Arbiter, "only the arbiter can resolve a dispute")
	require(!job.Cancelled, "job cancelled")
	require(idx >= 0 && idx < len(job.Milestones), "milestone index out of range")
	m := &job.Milestones[idx]
	require(m.Status == MilestoneDisputed, "milestone is not disputed")

	if release {
		m.Status = MilestoneReleased
		job.Released += m.Amount
		jobs.Set(strconv.Itoa(jobID), job)
		pay(cross(cur), job.Freelancer, m.Amount)
	} else {
		m.Status = MilestoneRefunded
		jobs.Set(strconv.Itoa(jobID), job)
		pay(cross(cur), job.Client, m.Amount)
	}
}

// CancelJob refunds the whole escrow to the client. Only the client, and
// only while every milestone is still pending (nothing released, refunded,
// or disputed yet).
func CancelJob(cur realm, jobID int) {
	job := mustGet(jobID)
	require(cur.Previous().Address() == job.Client, "only the client can cancel a job")
	require(!job.Cancelled, "job already cancelled")
	for i := range job.Milestones {
		require(job.Milestones[i].Status == MilestonePending, "cannot cancel: a milestone is already settled or disputed")
	}

	job.Cancelled = true
	jobs.Set(strconv.Itoa(jobID), job)
	pay(cross(cur), job.Client, job.Total)
}

// JobCount returns the number of jobs created so far.
func JobCount() int {
	return counter
}

// MilestoneStatus returns a milestone's status as a readable word.
func MilestoneStatus(jobID int, idx int) string {
	job := mustGet(jobID)
	require(idx >= 0 && idx < len(job.Milestones), "milestone index out of range")
	return statusString(job.Milestones[idx].Status)
}

func statusString(status int) string {
	switch status {
	case MilestonePending:
		return "pending"
	case MilestoneReleased:
		return "released"
	case MilestoneRefunded:
		return "refunded"
	case MilestoneDisputed:
		return "disputed"
	default:
		return "unknown"
	}
}

// Render shows one job (path = job id) or a summary of all jobs (empty path).
// User-supplied text is sanitized before it reaches the markdown output.
func Render(path string) string {
	if path == "" {
		if counter == 0 {
			return "Milestone — on-chain freelance escrow.\n\nNo jobs yet."
		}
		out := "Milestone — on-chain freelance escrow.\n\n"
		for i := 1; i <= counter; i++ {
			job := mustGet(i)
			out += ufmt.Sprintf("- #%d %s — %dugnot, %d/%d milestones released\n",
				i, sanitize.InlineText(job.Title), job.Total, countReleased(job), len(job.Milestones))
		}
		return out
	}
	id, err := strconv.Atoi(path)
	if err != nil || id < 1 || id > counter {
		return "Job not found."
	}
	job := mustGet(id)
	out := ufmt.Sprintf("# Job #%d: %s\n\n- client: %s\n- freelancer: %s\n- arbiter: %s\n- total: %dugnot\n- released: %dugnot\n- cancelled: %v\n",
		id, sanitize.InlineText(job.Title), job.Client, job.Freelancer, job.Arbiter, job.Total, job.Released, job.Cancelled)
	for i := range job.Milestones {
		m := job.Milestones[i]
		out += ufmt.Sprintf("- milestone %d: %s — %dugnot — %s\n",
			i, sanitize.InlineText(m.Description), m.Amount, statusString(m.Status))
	}
	return out
}

func countReleased(job *Job) int {
	n := 0
	for i := range job.Milestones {
		if job.Milestones[i].Status == MilestoneReleased {
			n++
		}
	}
	return n
}
