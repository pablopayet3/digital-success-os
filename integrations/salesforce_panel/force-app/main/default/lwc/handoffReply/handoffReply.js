// The handoff reply panel on a Task page. Synthetic data, fictional company.
// Shows what the person receives (the customer's words, what the agent did, the drafted
// reply), lets them edit the reply, and completes the task with an outcome in one click.
import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import getHandoff from '@salesforce/apex/HandoffReplyController.getHandoff';
import sendAndComplete from '@salesforce/apex/HandoffReplyController.sendAndComplete';

const DRAFT_HEADING = 'DRAFT REPLY TO THE CUSTOMER';
// A heading in the task's comments is a line in capitals, such as "NEXT STEP".
const isHeading = (line) => /^[A-Z][A-Z0-9 '’(),-]{3,}$/.test(line.trim());

// The task's comments, split into their sections: {heading: [lines]}.
function sections(description) {
    const found = {};
    let current = null;
    (description || '').split('\n').forEach((line) => {
        if (isHeading(line)) {
            current = line.trim();
            found[current] = [];
        } else if (current) {
            found[current].push(line.replace(/^•\s*/, ''));
        }
    });
    return found;
}

const text = (lines) => (lines || []).join('\n').trim();

export default class HandoffReply extends LightningElement {
    @api recordId;
    reply = '';
    outcome = 'resolved';
    sending = false;
    wired;
    data;

    outcomes = [
        { label: 'Resolved: back into the play', value: 'resolved' },
        { label: 'Expansion opportunity: Sales owns it', value: 'expansion_opportunity' },
        { label: 'Saved: the customer stays', value: 'saved' },
        { label: 'Not a fit: the play ends', value: 'not_a_fit' },
        { label: 'No response', value: 'no_response' },
        { label: 'The agent should have handled this', value: 'agent_should_have_handled' }
    ];

    @wire(getHandoff, { taskId: '$recordId' })
    load(result) {
        this.wired = result;
        if (result.data) {
            this.data = result.data;
            const parts = sections(result.data.description);
            const draftKey = Object.keys(parts).find((key) => key.startsWith(DRAFT_HEADING));
            const draft = draftKey ? parts[draftKey] : [];
            this.to = draft.length && draft[0].startsWith('To:') ? draft[0] : null;
            if (!this.reply) {
                this.reply = text(this.to ? draft.slice(1) : draft);
            }
            this.customerWords = text(parts["IN THE CUSTOMER'S WORDS"]);
            this.agentDid = text(parts['WHAT THE AGENT DID']);
            this.nextStep = text(parts['NEXT STEP']);
        }
    }

    get loaded() {
        return Boolean(this.data);
    }

    get done() {
        return this.data && this.data.status === 'Completed';
    }

    get notDone() {
        return !this.done;
    }

    get cantSend() {
        return this.sending || !this.reply || !this.reply.trim();
    }

    handleReply(event) {
        this.reply = event.target.value;
    }

    handleOutcome(event) {
        this.outcome = event.detail.value;
    }

    async handleSend() {
        this.sending = true;
        try {
            await sendAndComplete({ taskId: this.recordId, reply: this.reply, outcome: this.outcome });
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Reply logged and task completed',
                    message: 'The outcome goes back to the play.',
                    variant: 'success'
                })
            );
            await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
            await refreshApex(this.wired);
        } catch (error) {
            const message = (error && error.body && error.body.message) || 'Something went wrong.';
            this.dispatchEvent(new ShowToastEvent({ title: 'Not sent', message, variant: 'error' }));
        } finally {
            this.sending = false;
        }
    }
}
