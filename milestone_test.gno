package milestone

import (
	"chain"
	"testing"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
)

func resetTestState() {
	jobs = avl.Tree{}
	counter = 0
}

func setupJob(cur realm, t *testing.T, client address, freelancer address, arbiter address) int {
	pkgAddr := chain.PackageAddress("gno.land/r/milestone")
	testing.IssueCoins(pkgAddr, chain.Coins{{Denom: "ugnot", Amount: 1000000}})
	testing.SetRealm(testing.NewUserRealm(client))
	testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 300}})
	id := CreateJob(cross(cur),
		freelancer, arbiter, "Build a landing page",
		[]string{"Design mockup", "Ship the site"},
		[]int64{100, 200})
	uassert.Equal(t, 1, id)
	return id
}

func TestCreateAndApprove(cur realm, t *testing.T) {
	defer resetTestState()

	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	id := setupJob(cur, t, client, freelancer, arbiter)
	job := mustGet(id)
	uassert.Equal(t, client, job.Client)
	uassert.Equal(t, freelancer, job.Freelancer)
	uassert.Equal(t, int64(300), job.Total)
	uassert.Equal(t, int64(0), job.Released)
	uassert.Equal(t, "pending", MilestoneStatus(id, 0))

	// Only the client can approve.
	testing.SetRealm(testing.NewUserRealm(freelancer))
	uassert.AbortsWithMessage(t, cur, "only the client can approve a milestone", func() {
		ApproveMilestone(cross(cur), id, 0)
	})

	// Client approves milestone 0 (100ugnot).
	testing.SetRealm(testing.NewUserRealm(client))
	ApproveMilestone(cross(cur), id, 0)
	uassert.Equal(t, "released", MilestoneStatus(id, 0))
	uassert.Equal(t, int64(100), mustGet(id).Released)

	// Approving twice aborts.
	uassert.AbortsWithMessage(t, cur, "milestone is not pending", func() {
		ApproveMilestone(cross(cur), id, 0)
	})

	// Approve milestone 1 (200ugnot) — job fully paid out.
	ApproveMilestone(cross(cur), id, 1)
	uassert.Equal(t, "released", MilestoneStatus(id, 1))
	uassert.Equal(t, int64(300), mustGet(id).Released)

	// Render shows the finished job.
	uassert.Equal(t, "Build a landing page", mustGet(id).Title)
}

func TestCreateWrongAmountAborts(cur realm, t *testing.T) {
	defer resetTestState()

	pkgAddr := chain.PackageAddress("gno.land/r/milestone")
	testing.IssueCoins(pkgAddr, chain.Coins{{Denom: "ugnot", Amount: 1000000}})
	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	// Milestones sum to 300 but only 250ugnot is sent.
	testing.SetRealm(testing.NewUserRealm(client))
	testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 250}})
	uassert.AbortsWithMessage(t, cur, "sent ugnot must equal the sum of milestone amounts", func() {
		CreateJob(cross(cur),
			freelancer, arbiter, "Bad job",
			[]string{"A", "B"},
			[]int64{100, 200})
	})
	uassert.Equal(t, 0, JobCount())
}

func TestCreateValidationAborts(cur realm, t *testing.T) {
	defer resetTestState()

	pkgAddr := chain.PackageAddress("gno.land/r/milestone")
	testing.IssueCoins(pkgAddr, chain.Coins{{Denom: "ugnot", Amount: 1000000}})
	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	testing.SetRealm(testing.NewUserRealm(client))
	testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 100}})

	// Freelancer must differ from client.
	uassert.AbortsWithMessage(t, cur, "freelancer must differ from client", func() {
		CreateJob(cross(cur), client, arbiter, "Self job", []string{"A"}, []int64{100})
	})
	// Arbiter must be a third party.
	uassert.AbortsWithMessage(t, cur, "arbiter must be a third party", func() {
		CreateJob(cross(cur), freelancer, client, "Bad arbiter", []string{"A"}, []int64{100})
	})
	// Amounts must be positive.
	uassert.AbortsWithMessage(t, cur, "milestone amount must be positive", func() {
		CreateJob(cross(cur), freelancer, arbiter, "Zero job", []string{"A"}, []int64{0})
	})
	uassert.Equal(t, 0, JobCount())
}

func TestDisputeRefund(cur realm, t *testing.T) {
	defer resetTestState()

	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	id := setupJob(cur, t, client, freelancer, arbiter)

	// Freelancer opens a dispute on milestone 0.
	testing.SetRealm(testing.NewUserRealm(freelancer))
	OpenDispute(cross(cur), id, 0)
	uassert.Equal(t, "disputed", MilestoneStatus(id, 0))

	// Client can no longer approve a disputed milestone.
	testing.SetRealm(testing.NewUserRealm(client))
	uassert.AbortsWithMessage(t, cur, "milestone is not pending", func() {
		ApproveMilestone(cross(cur), id, 0)
	})

	// Only the arbiter can resolve.
	uassert.AbortsWithMessage(t, cur, "only the arbiter can resolve a dispute", func() {
		ResolveDispute(cross(cur), id, 0, true)
	})

	// Arbiter refunds the client.
	testing.SetRealm(testing.NewUserRealm(arbiter))
	ResolveDispute(cross(cur), id, 0, false)
	uassert.Equal(t, "refunded", MilestoneStatus(id, 0))
	uassert.Equal(t, int64(0), mustGet(id).Released)
	// The other milestone is untouched and still approvable.
	uassert.Equal(t, "pending", MilestoneStatus(id, 1))
}

func TestDisputeRelease(cur realm, t *testing.T) {
	defer resetTestState()

	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	id := setupJob(cur, t, client, freelancer, arbiter)

	testing.SetRealm(testing.NewUserRealm(client))
	OpenDispute(cross(cur), id, 1)
	uassert.Equal(t, "disputed", MilestoneStatus(id, 1))

	testing.SetRealm(testing.NewUserRealm(arbiter))
	ResolveDispute(cross(cur), id, 1, true)
	uassert.Equal(t, "released", MilestoneStatus(id, 1))
	uassert.Equal(t, int64(200), mustGet(id).Released)
}

func TestCancelRefunds(cur realm, t *testing.T) {
	defer resetTestState()

	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	id := setupJob(cur, t, client, freelancer, arbiter)

	// Freelancer cannot cancel.
	testing.SetRealm(testing.NewUserRealm(freelancer))
	uassert.AbortsWithMessage(t, cur, "only the client can cancel a job", func() {
		CancelJob(cross(cur), id)
	})

	// Client cancels before anything settles: whole escrow refunds.
	testing.SetRealm(testing.NewUserRealm(client))
	CancelJob(cross(cur), id)
	uassert.True(t, mustGet(id).Cancelled)
	uassert.Equal(t, "pending", MilestoneStatus(id, 0))

	// Cancelling again aborts.
	uassert.AbortsWithMessage(t, cur, "job already cancelled", func() {
		CancelJob(cross(cur), id)
	})
}

func TestCancelAfterApproveAborts(cur realm, t *testing.T) {
	defer resetTestState()

	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	id := setupJob(cur, t, client, freelancer, arbiter)

	testing.SetRealm(testing.NewUserRealm(client))
	ApproveMilestone(cross(cur), id, 0)
	uassert.AbortsWithMessage(t, cur, "cannot cancel: a milestone is already settled or disputed", func() {
		CancelJob(cross(cur), id)
	})
}

func TestRender(cur realm, t *testing.T) {
	defer resetTestState()

	client := testutils.TestAddress("client1")
	freelancer := testutils.TestAddress("freelancer1")
	arbiter := testutils.TestAddress("arbiter1")

	uassert.Equal(t, "Milestone — on-chain freelance escrow.\n\nNo jobs yet.", Render(""))

	id := setupJob(cur, t, client, freelancer, arbiter)
	uassert.Equal(t, 1, JobCount())

	list := Render("")
	uassert.True(t, len(list) > 0)
	detail := Render("1")
	uassert.True(t, len(detail) > 0)
	uassert.Equal(t, "Job not found.", Render("99"))
	uassert.Equal(t, "Job not found.", Render("not-a-number"))
	_ = id
}
